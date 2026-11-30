#!/bin/bash
# PROTOTYPE: feeds PreToolUse JSON to the guard and prints a result table.
G=$(dirname "$0")/hook-probe/scripts/guard-bash.sh
REPO=$(cd "$(dirname "$0")/scratch-repo" && pwd)
run() { # expected  cwd  command
  local exp=$1 cwd=$2 c=$3 out got
  out=$(jq -nc --arg c "$c" --arg d "$cwd" '{hook_event_name:"PreToolUse",tool_name:"Bash",cwd:$d,tool_input:{command:$c}}' | "$G")
  case "$out" in *'"deny"'*) got=block;; *) got=allow;; esac
  [ "$got" = "$exp" ] && ok=PASS || ok=FAIL
  printf '| %s | `%s` | %s | %s | %s |\n' "$ok" "$c" "$(basename "$cwd")" "$exp" "$got"
}
M=$REPO; F=$REPO/sub
run allow $F 'git push'
run block $M 'git push'
run block $F 'git push origin main'
run block $F 'git push origin HEAD:main'
run block $F 'git push origin HEAD:refs/heads/master'
run block $F 'git push -f origin feature'
run block $F 'git push --force-with-lease'
run block $F 'git push -uf origin feature'
run block $F 'git push origin +feature'
run block $F 'git -C ../ push origin feature'
run block $F 'cd .. && git push'
run block $M 'git -C sub/.. push'
run block $F 'npm test && git push origin main'
run block $F 'echo hi; git reset --hard HEAD~1'
run block $F 'bash -c "git branch -D old"'
run block $F 'git branch -d -f old'
run block $F 'rm -rf node_modules'
run block $F 'rm -r -f dist'
run block $F 'rm -fR dist'
run block $F 'cd /tmp && /bin/rm --recursive --force x'
run allow $F 'git push -u origin feature'
run allow $F 'git status && git commit -m "fix main nav"'
run allow $F 'git reset --soft HEAD~1'
run allow $F 'git branch -d merged'
run allow $F 'rm old.png'
run allow $F 'rm -r build'
run allow $F 'npm run dev'
run allow $F 'ls -la'
