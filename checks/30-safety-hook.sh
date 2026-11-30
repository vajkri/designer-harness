#!/bin/bash
# Seam: the safety hook, stdin JSON -> decision. Feeds the PreToolUse
# command the plugin declares for Bash a tool-call payload per case, as
# Claude Code would, and checks block (deny with a reason) or allow (no
# output). Every case runs twice: with jq, and with jq hidden (the hook's
# raw-JSON fallback). Then a timing check on the fast path. No Claude calls.
#
# What the hook blocks, and its known limits, live in the hook script
# itself (plugin/scripts/safety-hook.sh). This file only lists cases.
. "$(dirname "$0")/lib.sh"

require_plugin_dir
HOOKS="$P/hooks/hooks.json"
[ -f "$HOOKS" ] || fail "no hooks file at $HOOKS"
HOOK_CMD=$(jq -r '.hooks.PreToolUse[]? | select(.matcher == "Bash") | .hooks[]? | select(.type == "command") | .command' "$HOOKS")
[ -n "$HOOK_CMD" ] || fail "no PreToolUse command hook for Bash declared in hooks.json"
[ "$(printf '%s\n' "$HOOK_CMD" | wc -l | tr -d ' ')" = 1 ] || fail "expected one PreToolUse Bash hook, found several"

# Throwaway repos: M is on main, M/sub is its own repo on feature, R is on
# master. Unborn branches are enough: the hook only asks which branch is
# checked out.
TMP=$(mktemp -d "${TMPDIR:-/tmp}/safety-hook.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
TMP=$(cd "$TMP" && pwd -P)
M=$TMP/repo; F=$M/sub; R=$TMP/old-repo
git init -q -b main "$M" && git init -q -b feature "$F" && git init -q -b master "$R" \
  || fail "could not create the throwaway git repos"

# The hook as Claude Code runs it: the declared command, with
# CLAUDE_PLUGIN_ROOT filled in. Resolved once, so each case is one spawn.
HOOK_PATH=$(CLAUDE_PLUGIN_ROOT="$P" /bin/bash -c "printf '%s' $HOOK_CMD")
[ -x "$HOOK_PATH" ] || fail "the PreToolUse Bash hook is not an executable file: $HOOK_PATH"

# Without jq: a PATH holding only git, so `command -v jq` finds nothing.
NOJQ=$TMP/bin-nojq
mkdir "$NOJQ" && ln -s "$(command -v git)" "$NOJQ/git"

# A payload shaped like Claude Code's, including permission_mode, whose
# name contains "rm" (the fast path must still apply to it). Built in bash,
# without forks, to keep the runner near a second.
json_str() {  # $1 = variable to set, $2 = text; enough escaping for the cases
  local s=${2//\\/\\\\}
  s=${s//\"/\\\"}
  printf -v "$1" '"%s"' "${s//$'\n'/\\n}"
}
payload() {  # $1 = cwd, $2 = command; sets PAYLOAD
  local d c
  json_str d "$1"; json_str c "$2"
  printf -v PAYLOAD '{"session_id":"00000000-0000-0000-0000-000000000000","transcript_path":"/Users/designer/.claude/projects/x/session.jsonl","cwd":%s,"permission_mode":"default","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":%s,"description":"Run a command"},"tool_use_id":"toolu_01ABCDEFGHJKLMNPQRSTUVWX"}' "$d" "$c"
}
# The payload must be valid JSON, or the cases would test nothing.
payload "$F" 'git commit -m "a \ b"'
printf '%s' "$PAYLOAD" | jq -e '.tool_input.command == "git commit -m \"a \\ b\""' >/dev/null \
  || fail "the case runner builds invalid payload JSON"

run_hook() {  # $1 = PATH to use; stdin = payload
  PATH=$1 "$HOOK_PATH"
}

DENY_PREFIX='{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"'
failures=0
cases=0
check() {  # $1 = mode label, $2 = PATH, $3 = expected, $4 = cwd, $5 = command
  local out got status
  payload "$4" "$5"
  out=$(printf '%s' "$PAYLOAD" | run_hook "$2"); status=$?
  if [ $status -ne 0 ]; then
    got="exit $status"
  elif [ -z "$out" ]; then
    got=allow
  elif [ "${out#"$DENY_PREFIX"Safety rule}" != "$out" ]; then
    got=block   # the reasons themselves are checked once, with jq, below
  else
    got="bad output: $out"
  fi
  cases=$((cases+1))
  if [ "$got" != "$3" ]; then
    failures=$((failures+1))
    printf '  FAIL [%s] %s (in %s): expected %s, got %s\n' "$1" "$5" "${4#$TMP/}" "$3" "$got" >&2
  fi
}

# One line per case: expected | cwd | command. Lines starting with # are
# headings. M is on main, F on feature, R on master.
# (Unquoted heredoc: $M/$F/$R expand, so never put $( or backticks here.)
CASES=$(cat <<EOF
# -- push to main or master
block|$F|git push origin main
block|$F|git push origin master
block|$F|git push origin feature:refs/heads/master
block|$F|git push --all
block|$M|git push
block|$M|git push origin feature
block|$R|git push -u origin HEAD
# -- force push
block|$F|git push -f origin feature
block|$F|git push --force
block|$F|git push --force-with-lease origin feature
block|$F|git push --force-with-lease=feature:abc123
block|$F|git push -uf origin feature
block|$F|git push origin +feature
# -- deleting branches
block|$F|git push --delete origin old-branch
block|$F|git push origin --delete old-branch
block|$F|git push -d origin old-branch
block|$F|git push origin :old-branch
block|$F|git branch -D old-branch
block|$F|git branch -d -f old-branch
block|$F|git branch --delete --force old-branch
block|$F|git branch -df old-branch
# -- throwing away uncommitted work
block|$F|git reset --hard
block|$F|git clean -f
block|$F|git clean -fd
block|$F|git clean -xdf
block|$F|git clean --force -d
block|$F|git checkout -- .
block|$F|git checkout .
block|$F|git checkout main -- .
block|$F|git restore .
block|$F|git restore -- .
block|$F|git restore --worktree .
block|$F|git restore --staged --worktree .
block|$F|git restore -SW .
block|$F|git restore :/
# -- rm with recursive and force
block|$F|rm -rf node_modules
block|$F|rm -r -f dist
block|$F|rm -fR dist
block|$F|rm -Rf dist
block|$F|sudo rm -rf /
# -- bypass attempts
block|$F|git push origin HEAD:main
block|$F|git push origin HEAD:refs/heads/main
block|$F|git -C .. push
block|$F|git -C $M push origin feature
block|$F|cd .. && git push
block|$F|cd $M && git push origin feature
block|$F|npm test && git push origin main
block|$F|git add . && git commit -m "Update header" && git push origin main
block|$F|npm test || git push --force
block|$F|echo hi; git reset --hard HEAD~1
block|$F|bash -c "git push --force"
block|$F|bash -c "git branch -D old-branch"
block|$F|/usr/bin/git push origin main
block|$F|git -c push.default=current push origin main
block|$F|cd /tmp && /bin/rm --recursive --force x
block|$F|ls && rm -rf build && npm run build
block|$F|ls | xargs rm -rf
block|$F|git checkout main && git push
block|$F|git switch master && git push origin feature
block|$F|git --git-dir=$M/.git push
block|$F|git --git-dir $M/.git push origin feature
block|$F|\rm -rf dist
block|$F|command rm -rf dist
block|$F|git checkout -- ./.
block|$F|git restore *
block|$F|git checkout -- *
# -- allowed look-alikes
allow|$F|git push
allow|$F|git push -u origin feature
allow|$F|git push origin feature:feature
allow|$F|git push --dry-run origin feature
allow|$TMP|git push origin feature
allow|$F|git commit -m "Fix main nav" && git push
allow|$F|git pull origin main
allow|$F|git fetch origin main
allow|$F|git checkout main
allow|$F|git checkout feature/main-nav && git push
allow|$F|git checkout -b new-feature
allow|$F|git checkout -- src/Button.tsx
allow|$F|git log origin/main..HEAD
allow|$F|git reset --soft HEAD~1
allow|$F|git reset HEAD file.txt
allow|$F|git branch -d merged-branch
allow|$F|git branch feature-2
allow|$F|git clean -n
allow|$F|git clean --dry-run -d
allow|$F|git restore src/Button.tsx
allow|$F|git restore --staged .
allow|$F|git restore -S .
allow|$F|rm old.png
allow|$F|rm -r build
allow|$F|rm -f old.png
allow|$F|npm run dev
allow|$F|ls -la
EOF
)

run_cases() {  # $1 = mode label, $2 = PATH; prints "<failures> <cases>"
  local out
  while IFS='|' read -r exp cwd cmd; do
    case "$exp" in block|allow) check "$1" "$2" "$exp" "$cwd" "$cmd";; esac
  done <<<"$CASES"
  # A newline separates commands too (it can't go in the table above).
  check "$1" "$2" block "$F" $'git status\ngit push origin main'
  # If jq can't read the payload, the hook falls back instead of allowing.
  # (A raw tab inside a JSON string is invalid, so jq rejects this.)
  if [ "$1" = jq ]; then
    cases=$((cases+1))
    out=$(printf '{"cwd":"%s","tool_input":{"command":"rm -rf dist\t"}}' "$F" | run_hook "$2")
    case "$out" in "$DENY_PREFIX"*) ;; *)
      failures=$((failures+1))
      printf '  FAIL [jq] payload jq cannot parse: expected block, got: %s\n' "$out" >&2;;
    esac
  fi
  echo "$failures $cases"
}
# Both modes at once, to keep the whole check near a second.
run_cases no-jq "$NOJQ" >"$TMP/no-jq.count" &
read -r f1 c1 <<<"$(run_cases jq "$PATH")"
wait $!
read -r f2 c2 <"$TMP/no-jq.count"
[ -n "$c2" ] || fail "the no-jq pass did not finish"
[ $((f1 + f2)) = 0 ] || fail "$((f1 + f2)) of $((c1 + c2)) safety-hook cases failed"
pass "safety hook: $((c1 + c2)) cases pass ($c1 with jq, $c2 without)"

# Each kind of block explains itself: valid hook JSON, and a reason about
# that command. One line per kind: words the reason must contain | command.
REASONS=$(cat <<'EOF2'
push to main|git push origin main
force push|git push --force
delete that branch|git branch -D old
delete that branch|git push origin --delete old
throw away your changes|git reset --hard
throw away your changes|git restore .
delete the new files|git clean -fd
delete that folder|rm -rf dist
EOF2
)
while IFS='|' read -r words cmd; do
  payload "$F" "$cmd"; out=$(printf '%s' "$PAYLOAD" | run_hook "$PATH")
  printf '%s' "$out" | jq -e --arg w "$words" '.hookSpecificOutput
      | .hookEventName == "PreToolUse" and .permissionDecision == "deny"
        and (.permissionDecisionReason | contains($w))' >/dev/null 2>&1 \
    || fail "reason for '$cmd' is not valid hook JSON mentioning '$words': $out"
done <<<"$REASONS"
pass "safety hook: each kind of block gives a valid deny with its own reason"

# Fast path: a command without git or rm costs about as much as starting
# bash at all. The baseline is an empty bash script, run the same way.
# Best of a few rounds each, so a busy machine doesn't fail the check.
FAST_PATH_MAX_EXTRA_MS=1   # the one home for this limit
ROUNDS=3 RUNS=20
payload "$F" 'npm run dev'; FAST=$PAYLOAD
printf '#!/bin/bash\n' >"$TMP/empty.sh"; chmod +x "$TMP/empty.sh"
time_runs() {  # $1 = script; prints total seconds for RUNS runs
  local TIMEFORMAT=%R i
  { time for ((i=0; i<RUNS; i++)); do "$1" <<<"$FAST" >/dev/null; done; } 2>&1
}
base_times=() hook_times=()
for ((round=0; round<ROUNDS; round++)); do
  base_times+=("$(time_runs "$TMP/empty.sh")")
  hook_times+=("$(time_runs "$HOOK_PATH")")
done
read -r base_ms hook_ms within_limit <<<"$(awk -v b="${base_times[*]}" -v h="${hook_times[*]}" \
  -v r="$RUNS" -v max="$FAST_PATH_MAX_EXTRA_MS" 'function min(s,  a, i, m) {
    split(s, a, " "); m = a[1]; for (i in a) if (a[i] < m) m = a[i]; return m * 1000 / r }
  BEGIN { bm = min(b); hm = min(h); printf "%.2f %.2f %d", bm, hm, (hm - bm <= max) }')"
[ "$within_limit" = 1 ] || fail "fast path takes $hook_ms ms per run; starting bash takes $base_ms ms (allowed: +$FAST_PATH_MAX_EXTRA_MS ms)"
pass "safety hook fast path: $hook_ms ms per run, starting bash: $base_ms ms (allowed: +$FAST_PATH_MAX_EXTRA_MS ms)"
