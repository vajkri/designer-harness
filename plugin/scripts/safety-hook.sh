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
#   or grep 'rm -rf' docs is blocked with the rm -rf reason.
# - A refspec ending in /main or /master is treated as main, so a branch
#   named like feature/main can't be pushed either.
# - While main or master is checked out, every push is blocked, even
#   git push origin feature.
# - Only whole-repo discards are blocked (pathspec . ./ :/); git checkout
#   -- src/ or git restore src/ still discard that folder's changes.
# - rm -r alone and rm -f alone are allowed; only both together block.
# - The fast path only skips commands with no git or rm anywhere in them
#   (words like "form" or "digital" also take the slow path, which is
#   still correct, just a few milliseconds slower).

# ---- Blocked commands: this is their only home. ------------------------
# Each reason is shown to the designer and to Claude. Plain words, saying
# what happens instead. Fixed strings without double quotes or
# backslashes, so they go into JSON as they are.
P_='Safety rule (designer harness):'

# git push that targets main or master (main, master, HEAD:main,
# x:refs/heads/master, --all, --mirror), and any git push while main or
# master is the checked-out branch.
R_MAIN="$P_ I didn't push to main, because that's the shared version everyone works from. I'll put your changes on their own branch and open a pull request instead, so they're reviewed before they go live."

# Force push: -f (also combined, like -uf), --force, --force-with-lease,
# --force-if-includes, or a +refspec.
R_FORCE="$P_ I didn't force push, because that can overwrite other people's work on GitHub. I'll push normally instead. If GitHub refuses, I'll explain why and we can ask a developer."

# Deleting a branch: git branch -D (or -d with -f / --delete --force), and
# git push --delete / -d / :branch / --prune.
R_BRANCH="$P_ I didn't delete that branch, because its work may not be saved anywhere else. If the work is merged and the branch is really done, ask a developer to delete it."

# Throwing away uncommitted changes: git reset --hard, git checkout -- .
# (or git checkout . / git checkout <branch> -- .), git restore . (unless
# only --staged, which keeps the changes). The whole repo means the
# pathspec . ./ or :/
R_DISCARD="$P_ I didn't throw away your uncommitted changes, because they can't be brought back afterwards. I'll save them in a commit first, or undo only the specific files you name."

# Deleting untracked files: git clean with -f / --force.
R_CLEAN="$P_ I didn't delete your untracked files, because files that were never committed can't be brought back. I'll list them first, and we'll decide which ones to remove."

# rm with recursive and force flags together (rm -rf, rm -r -f, rm -fR,
# rm --recursive --force).
R_RM="$P_ I didn't delete that folder, because rm -rf removes everything in it for good, without the Trash. I'll delete only the specific files you name, or move the folder to the Trash instead."

# ---- Fast path ------------------------------------------------------------
# Read stdin with a builtin (no fork) and take the command out with a bash
# regex. A command without "git" or "rm" in it is allowed straight away.
IFS= read -r -d '' input
re='"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
if [[ $input =~ $re ]]; then raw_cmd=${BASH_REMATCH[1]}; else raw_cmd=$input; fi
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
  re_cwd='"cwd"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  hook_cwd=
  [[ $input =~ $re_cwd ]] && hook_cwd=$(json_unescape "${BASH_REMATCH[1]}")
fi
[ -z "$cmd" ] && exit 0
[ -z "$hook_cwd" ] && hook_cwd=$PWD

# Flatten: quotes out, and shell separators become ' ; ', so chains and
# bash -c "..." payloads are checked too.
s=$cmd
s=${s//\"/ }; s=${s//\'/ }; s=${s//\`/ ; }
s=${s//\$(/ ; }; s=${s//(/ ; }; s=${s//)/ ; }
s=${s//&&/ ; }; s=${s//||/ ; }; s=${s//|/ ; }; s=${s//&/ ; }
s=${s//;/ ; }; s=${s//$'\n'/ ; }
read -r -a T <<<"$s"
n=${#T[@]}

check_rm() {  # $1 = index of the token after "rm"
  local i=$1 rec=0 force=0 a
  while [ "$i" -lt "$n" ] && [ "${T[$i]}" != ";" ]; do
    a=${T[$i]}
    case "$a" in
      --recursive) rec=1;; --force) force=1;;
      --*) ;;
      -*) case "$a" in *[rR]*) rec=1;; esac; case "$a" in *f*) force=1;; esac;;
    esac
    i=$((i+1))
  done
  [ $rec = 1 ] && [ $force = 1 ] && deny "$R_RM"
}

check_push() {  # $1 = repo dir; then the push arguments
  local dir=$1 pos=0 skip=0 a cur
  shift
  for a in "$@"; do
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$a" in
      --force|--force-with-lease*|--force-if-includes) deny "$R_FORCE";;
      --delete|--prune) deny "$R_BRANCH";;
      --all|--mirror) deny "$R_MAIN";;
      -o|--push-option|--repo|--receive-pack|--exec) skip=1;;
      --*) ;;
      -*f*) deny "$R_FORCE";;            # -f, -uf, -fu ...
      -*d*) deny "$R_BRANCH";;           # -d, -ud ...
      -*) ;;
      *)
        pos=$((pos+1))
        [ $pos -lt 2 ] && continue       # the first one is the remote
        case "$a" in +*) deny "$R_FORCE";; :*) deny "$R_BRANCH";; esac
        case "$a" in main|master|*:main|*:master|*/main|*/master) deny "$R_MAIN";; esac
        ;;
    esac
  done
  # On main or master, any push is blocked, even a plain `git push`.
  cur=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)
  case "$cur" in main|master) deny "$R_MAIN";; esac
}

check_git() {  # $1 = index of the token after "git"
  local i=$1 dir=$hook_cwd sub="" d
  # Skip git's global options to find the subcommand; -C changes the repo.
  while [ "$i" -lt "$n" ]; do
    case "${T[$i]}" in
      -C) d=${T[$((i+1))]}
          case "$d" in /*) dir=$d;; *) dir=$dir/$d;; esac
          i=$((i+2));;
      -c|--git-dir|--work-tree|--namespace) i=$((i+2));;
      -*) i=$((i+1));;
      *) sub=${T[$i]}; i=$((i+1)); break;;
    esac
  done
  local args=()
  while [ "$i" -lt "$n" ] && [ "${T[$i]}" != ";" ]; do args+=("${T[$i]}"); i=$((i+1)); done

  local a del=0 force=0 whole=0 staged=0 worktree=0 skip=0
  case "$sub" in
    push) check_push "$dir" ${args[@]+"${args[@]}"};;
    reset)
      for a in ${args[@]+"${args[@]}"}; do [ "$a" = --hard ] && deny "$R_DISCARD"; done;;
    branch)
      for a in ${args[@]+"${args[@]}"}; do
        case "$a" in
          --delete) del=1;; --force) force=1;;
          --*) ;;
          -*D*) deny "$R_BRANCH";;
          -*) case "$a" in *d*) del=1;; esac; case "$a" in *f*) force=1;; esac;;
        esac
      done
      [ $del = 1 ] && [ $force = 1 ] && deny "$R_BRANCH";;
    clean)
      for a in ${args[@]+"${args[@]}"}; do
        case "$a" in --force) deny "$R_CLEAN";; --*) ;; -*f*) deny "$R_CLEAN";; esac
      done;;
    checkout)
      for a in ${args[@]+"${args[@]}"}; do
        case "$a" in .|./|:/) deny "$R_DISCARD";; esac
      done;;
    restore)
      for a in ${args[@]+"${args[@]}"}; do
        if [ $skip = 1 ]; then skip=0; continue; fi
        case "$a" in
          .|./|:/) whole=1;;
          --staged) staged=1;; --worktree) worktree=1;;
          -s|--source) skip=1;;
          --*) ;;
          -*) case "$a" in *S*) staged=1;; esac; case "$a" in *W*) worktree=1;; esac;;
        esac
      done
      # --staged alone only unstages; the changes stay in the files.
      [ $whole = 1 ] && { [ $staged = 0 ] || [ $worktree = 1 ]; } && deny "$R_DISCARD";;
  esac
}

for ((k=0; k<n; k++)); do
  case "${T[$k]}" in
    git|*/git) check_git $((k+1));;
    rm|*/rm)   check_rm  $((k+1));;
    cd)  # follow `cd x && git push`, so the branch check looks in the right repo
      d=${T[$((k+1))]}
      case "$d" in ""|";") ;; /*) hook_cwd=$d;; "~"*) hook_cwd=$HOME${d#\~};; *) hook_cwd=$hook_cwd/$d;; esac;;
  esac
done
exit 0
