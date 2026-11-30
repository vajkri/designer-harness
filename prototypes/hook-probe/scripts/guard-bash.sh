#!/bin/bash
# PROTOTYPE, throwaway. PreToolUse(Bash) guard for designers.
# Blocks: push to main/master (target or current branch), any force push,
# git reset --hard, git branch -D, rm -rf. Everything else: exit 0, fast.

# Read all of stdin with a builtin (no fork).
IFS= read -r -d '' input

# ---- Fast path: no "git" and no "rm" anywhere in the payload -> allow.
case "$input" in
  *git*|*rm*) ;;
  *) exit 0 ;;
esac

# ---- Slow path: extract the command and cwd.
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
  hook_cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
else
  cmd=$input   # coarse fallback: scan the raw JSON
  hook_cwd=$PWD
fi
[ -z "$cmd" ] && exit 0
[ -z "$hook_cwd" ] && hook_cwd=$PWD

deny() {
  # Reasons are fixed strings without quotes, so no JSON escaping is needed.
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$1"
  exit 0
}

R_MAIN="Blocked by the designer safety rules: this would push straight to the main branch, which everyone shares. Push to your own branch and open a pull request instead."
R_FORCE="Blocked by the designer safety rules: a force push can overwrite other people's work on GitHub. Push normally, or ask a developer for help."
R_RESET="Blocked by the designer safety rules: git reset --hard throws away uncommitted work and cannot be undone. Commit or stash your changes first, or ask a developer."
R_BRANCH="Blocked by the designer safety rules: git branch -D deletes a branch even if its work was never merged. Use git branch -d, which refuses when work would be lost."
R_RM="Blocked by the designer safety rules: rm -rf deletes files and folders permanently, without the Trash. Delete the specific files you mean, or move them to the Trash."

# Flatten: quotes out, shell separators become ' ; ' so chains and
# bash -c "..." payloads are scanned too.
s=$cmd
s=${s//\"/ }; s=${s//\'/ }; s=${s//\`/ ; }
s=${s//\$(/ ; }; s=${s//(/ ; }; s=${s//)/ ; }
s=${s//&&/ ; }; s=${s//||/ ; }; s=${s//|/ ; }; s=${s//&/ ; }
s=${s//;/ ; }; s=${s//$'\n'/ ; }
read -r -a T <<<"$s"
n=${#T[@]}

check_git() {  # $1 = index of the token after "git"
  local i=$1 dir=$hook_cwd sub=""
  # Skip git global options to find the subcommand.
  while [ "$i" -lt "$n" ]; do
    case "${T[$i]}" in
      -C) dir_arg=${T[$((i+1))]}; case "$dir_arg" in /*) dir=$dir_arg;; *) dir=$hook_cwd/$dir_arg;; esac; i=$((i+2));;
      -c|--git-dir|--work-tree|--namespace) i=$((i+2));;
      -*) i=$((i+1));;
      *) sub=${T[$i]}; i=$((i+1)); break;;
    esac
  done
  local args=() a
  while [ "$i" -lt "$n" ] && [ "${T[$i]}" != ";" ]; do args+=("${T[$i]}"); i=$((i+1)); done

  case "$sub" in
    push)
      local pos=0 refspecs=0 skip=0
      for a in "${args[@]}"; do
        if [ $skip = 1 ]; then skip=0; continue; fi
        case "$a" in
          --force|--force-with-lease*|--force-if-includes) deny "$R_FORCE";;
          --all|--mirror) deny "$R_MAIN";;
          -o|--push-option|--repo|--receive-pack|--exec) skip=1;;
          --*) ;;
          -*f*) deny "$R_FORCE";;          # -f, -uf, -fu ...
          -*) ;;
          *)
            pos=$((pos+1))
            if [ $pos -ge 2 ]; then
              refspecs=$((refspecs+1))
              case "$a" in +*) deny "$R_FORCE";; esac
              case "$a" in
                main|master|*:main|*:master|*/main|*/master) deny "$R_MAIN";;
              esac
            fi;;
        esac
      done
      # Current branch main/master -> block any push from it (spec).
      local cur
      cur=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)
      case "$cur" in main|master) deny "$R_MAIN";; esac
      ;;
    reset)
      for a in "${args[@]}"; do [ "$a" = "--hard" ] && deny "$R_RESET"; done ;;
    branch)
      local del=0 force=0
      for a in "${args[@]}"; do
        case "$a" in
          --delete) del=1;; --force) force=1;;
          --*) ;;
          -*D*) deny "$R_BRANCH";;
          -*) case "$a" in *d*) del=1;; esac; case "$a" in *f*) force=1;; esac;;
        esac
      done
      [ $del = 1 ] && [ $force = 1 ] && deny "$R_BRANCH" ;;
  esac
}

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

for ((k=0; k<n; k++)); do
  case "${T[$k]}" in
    git|*/git) check_git $((k+1));;
    rm|*/rm)   check_rm  $((k+1));;
    cd)  # track "cd x && git push" so the current-branch check looks in the right repo
      d=${T[$((k+1))]}
      case "$d" in ""|";") ;; /*) hook_cwd=$d;; "~"*) hook_cwd=$HOME${d#\~};; *) hook_cwd=$hook_cwd/$d;; esac;;
  esac
done
exit 0
