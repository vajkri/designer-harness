#!/bin/bash
# PreToolUse hook (matcher: Bash): the designer safety hook (ADR-0004).
# Reads the tool call as JSON on stdin. Blocks a dangerous command by
# printing permissionDecision "deny" with a reason; allows everything else
# by exiting 0 with no output. Pure bash 3.2 (the macOS default); jq on the
# slow path when present. No tokens, no network.
#
# Tested by checks/30-safety-hook.sh (cases, with and without jq, and a
# fast-path timing check). Add a case there when you change a rule here.
#
# Known limits. GitHub branch protection on project repos is the backstop
# for all of these (spec #1, ADR-0004):
# - Indirection is not followed: variables (G=git; $G push -f), eval,
#   aliases, and scripts in files. Neither is find -delete, or other tools
#   that delete (git checkout -f, git switch --discard-changes, mv over a
#   file).
# - Quoted text is checked like a command, so bash -c "..." is caught, but
#   so is text that only mentions a command: git commit -m 'fix rm -rf'
#   or grep 'rm -rf' docs is blocked with the rm -rf reason. git rm -rf is
#   blocked the same way.
# - A refspec ending in /main or /master is treated as main, so a branch
#   named like feature/main can't be pushed either.
# - While main or master is checked out, every push is blocked, even
#   git push origin feature. A switch to main or master earlier in the same
#   command (git checkout main && git push) counts as being on it; a switch
#   away from it does not.
# - Only whole-repo discards are blocked (see is_whole_repo below);
#   git checkout -- src/ or git restore src/ still discard that folder's
#   changes.
# - rm -r alone and rm -f alone are allowed; only both together block.
# - The fast path only skips commands with no git or rm anywhere in them
#   (words like "form" or "digital" also take the slow path, which is
#   still correct, just a few milliseconds slower).

# ---- Blocked commands: this is their only home. ------------------------
# Each reason is shown to the designer and to Claude. Plain words, saying
# what happens instead. Fixed strings without double quotes or
# backslashes, so they go into JSON as they are.
REASON_PREFIX='Safety rule (designer harness):'

# The shared branches nobody pushes to directly.
is_protected() {  # $1 = branch name
  case "$1" in main|master) return 0;; esac
  return 1
}

# git push that targets a protected branch (main, HEAD:main,
# x:refs/heads/master, --all, --mirror), and any git push while one is
# checked out.
R_MAIN="$REASON_PREFIX I didn't push to main, because that's the shared version everyone works from. I'll put your changes on their own branch and open a pull request instead, so they're reviewed before they go live."

# Force push: -f (also combined, like -uf), --force, --force-with-lease,
# --force-if-includes, or a +refspec.
R_FORCE="$REASON_PREFIX I didn't force push, because that can overwrite other people's work on GitHub. I'll push normally instead. If GitHub refuses, I'll explain why and we can ask a developer."

# Deleting a branch: git branch -D (or -d with -f / --delete --force), and
# git push --delete / -d / :branch / --prune.
R_BRANCH="$REASON_PREFIX I didn't delete that branch, because its work may not be saved anywhere else. If the work is merged and the branch is really done, ask a developer to delete it."

# Throwing away changes not yet saved in git: git reset --hard, and
# git checkout / git restore on the whole repo (git checkout -- . ,
# git checkout <branch> -- . , git restore .), except git restore --staged
# alone, which keeps the changes in the files.
R_DISCARD="$REASON_PREFIX I didn't throw away your changes, because changes that aren't saved in git yet can't be brought back. I'll save them in git first (a commit), or undo only the specific files you name."

# Pathspecs that mean the whole repo or folder.
is_whole_repo() {  # $1 = pathspec
  case "$1" in .|./|./.|:/|:/.|\*|./\*) return 0;; esac
  return 1
}

# Deleting files never saved in git: git clean with -f / --force.
R_CLEAN="$REASON_PREFIX I didn't delete the new files, because files that were never saved in git can't be brought back. I'll list them first, and we'll decide together which ones to remove."

# rm with recursive and force flags together (rm -rf, rm -r -f, rm -fR,
# rm --recursive --force, \rm -rf, /bin/rm -rf).
R_RM="$REASON_PREFIX I didn't delete that folder, because rm -rf removes everything in it for good, without the Trash. I'll delete only the specific files you name, or move the folder to the Trash instead."

# ---- Fast path ------------------------------------------------------------
# Read stdin with a builtin (no fork) and take the command out with a bash
# regex. A command without "git" or "rm" in it is allowed straight away.
IFS= read -r -d '' input

json_field() {  # $1 = key; sets FIELD to its raw (still escaped) string value
  local re='"'$1'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  FIELD=
  [[ $input =~ $re ]] && FIELD=${BASH_REMATCH[1]}
}

json_field command
raw_cmd=${FIELD:-$input}
case "$raw_cmd" in
  *git*|*rm*) ;;
  *) exit 0 ;;
esac

# ---- Slow path ------------------------------------------------------------
deny() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$1"
  exit 0
}

json_unescape() {  # minimal, for the no-jq fallback
  local s=$1 bs=$'\001'
  s=${s//\\\\/$bs}
  s=${s//\\\"/\"}; s=${s//\\n/$'\n'}; s=${s//\\t/$'\t'}; s=${s//\\\//\/}
  printf '%s' "${s//$bs/\\}"
}

# One jq call: the cwd on the first line, the command after it. If jq is
# missing or can't read the input, fall back to the raw JSON.
if command -v jq >/dev/null 2>&1 \
   && out=$(printf '%s' "$input" | jq -r '(.cwd // ""), (.tool_input.command // "")' 2>/dev/null); then
  hook_cwd=${out%%$'\n'*}
  cmd=${out#*$'\n'}
else
  cmd=$(json_unescape "$raw_cmd")
  json_field cwd
  hook_cwd=$(json_unescape "$FIELD")
fi
[ -z "$cmd" ] && exit 0
[ -z "$hook_cwd" ] && hook_cwd=$PWD

# Split into words. Quotes go, and shell separators become ' ; ', so
# chains and bash -c "..." payloads are checked too.
s=$cmd
s=${s//\"/ }; s=${s//\'/ }; s=${s//\`/ ; }
s=${s//\$(/ ; }; s=${s//(/ ; }; s=${s//)/ ; }
s=${s//&&/ ; }; s=${s//||/ ; }; s=${s//|/ ; }; s=${s//&/ ; }
s=${s//;/ ; }; s=${s//$'\n'/ ; }
read -r -a words <<<"$s"
word_count=${#words[@]}

# A protected branch switched to earlier in this command (git checkout main).
switched_to=

has_short_flag() {  # $1 = word, $2 = letter: is $1 like -xyz and holds $2?
  case "$1" in --*) return 1;; -*"$2"*) return 0;; esac
  return 1
}

check_rm() {  # $1 = index of the word after "rm"
  local i=$1 rec=0 force=0 a
  while [ "$i" -lt "$word_count" ] && [ "${words[$i]}" != ";" ]; do
    a=${words[$i]}
    case "$a" in --recursive) rec=1;; --force) force=1;; esac
    { has_short_flag "$a" r || has_short_flag "$a" R; } && rec=1
    has_short_flag "$a" f && force=1
    i=$((i+1))
  done
  [ $rec = 1 ] && [ $force = 1 ] && deny "$R_RM"
}

check_push() {  # git_opts must be set; $@ = the push arguments
  local pos=0 skip=0 a cur
  for a in "$@"; do
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$a" in
      --force|--force-with-lease*|--force-if-includes) deny "$R_FORCE";;
      --delete|--prune) deny "$R_BRANCH";;
      --all|--mirror) deny "$R_MAIN";;
      -o|--push-option|--repo|--receive-pack|--exec) skip=1;;
      -*) has_short_flag "$a" f && deny "$R_FORCE"   # -f, -uf ...
          has_short_flag "$a" d && deny "$R_BRANCH";;  # -d, -ud ...
      *)
        pos=$((pos+1))
        [ $pos -lt 2 ] && continue       # the first one is the remote
        case "$a" in +*) deny "$R_FORCE";; :*) deny "$R_BRANCH";; esac
        is_protected "${a##*[:/]}" && deny "$R_MAIN"   # main, HEAD:main, refs/heads/main
        ;;
    esac
  done
  # On a protected branch, any push is blocked, even a plain `git push`.
  cur=$switched_to
  [ -z "$cur" ] && cur=$(git "${git_opts[@]}" symbolic-ref --short -q HEAD 2>/dev/null)
  is_protected "$cur" && deny "$R_MAIN"
}

# git checkout / git switch: remember a switch to a protected branch.
note_switch() {  # $@ = the checkout or switch arguments
  local a
  for a in "$@"; do
    [ "$a" = -- ] && return
    is_protected "$a" && switched_to=$a
  done
}

check_git() {  # $1 = index of the word after "git"
  local i=$1 sub="" a
  # Skip git's global options to find the subcommand. The ones that pick
  # the repo are kept, so the branch check asks git about the same repo.
  git_opts=(-C "$hook_cwd")
  while [ "$i" -lt "$word_count" ]; do
    a=${words[$i]}
    case "$a" in
      -C|--git-dir|--work-tree) git_opts+=("$a" "${words[$((i+1))]}"); i=$((i+2));;
      --git-dir=*|--work-tree=*) git_opts+=("$a"); i=$((i+1));;
      -c|--namespace) i=$((i+2));;
      -*) i=$((i+1));;
      *) sub=$a; i=$((i+1)); break;;
    esac
  done
  local args=()
  while [ "$i" -lt "$word_count" ] && [ "${words[$i]}" != ";" ]; do args+=("${words[$i]}"); i=$((i+1)); done

  local del=0 force=0 whole=0 staged=0 worktree=0 skip=0
  case "$sub" in
    push) check_push "${args[@]}";;
    reset)
      for a in "${args[@]}"; do [ "$a" = --hard ] && deny "$R_DISCARD"; done;;
    branch)
      for a in "${args[@]}"; do
        case "$a" in --delete) del=1;; --force) force=1;; esac
        has_short_flag "$a" D && deny "$R_BRANCH"
        has_short_flag "$a" d && del=1
        has_short_flag "$a" f && force=1
      done
      [ $del = 1 ] && [ $force = 1 ] && deny "$R_BRANCH";;
    clean)
      for a in "${args[@]}"; do
        [ "$a" = --force ] && deny "$R_CLEAN"
        has_short_flag "$a" f && deny "$R_CLEAN"
      done;;
    checkout)
      for a in "${args[@]}"; do is_whole_repo "$a" && deny "$R_DISCARD"; done
      note_switch "${args[@]}";;
    switch)
      note_switch "${args[@]}";;
    restore)
      for a in "${args[@]}"; do
        if [ $skip = 1 ]; then skip=0; continue; fi
        case "$a" in
          --staged) staged=1;; --worktree) worktree=1;;
          -s|--source) skip=1;;
        esac
        is_whole_repo "$a" && whole=1
        has_short_flag "$a" S && staged=1
        has_short_flag "$a" W && worktree=1
      done
      # --staged alone only unstages; the changes stay in the files.
      [ $whole = 1 ] && { [ $staged = 0 ] || [ $worktree = 1 ]; } && deny "$R_DISCARD";;
  esac
}

for ((k=0; k<word_count; k++)); do
  case "${words[$k]}" in
    git|*/git|\\git) check_git $((k+1));;
    rm|*/rm|\\rm)    check_rm  $((k+1));;
    cd)  # follow `cd x && git push`, so the branch check looks in the right repo
      d=${words[$((k+1))]}
      case "$d" in ""|";") ;; /*) hook_cwd=$d;; "~"*) hook_cwd=$HOME${d#\~};; *) hook_cwd=$hook_cwd/$d;; esac;;
  esac
done
exit 0
