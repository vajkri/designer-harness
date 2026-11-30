#!/bin/bash
# Seam: the plugin's SessionStart hook. Runs each SessionStart command the
# plugin declares, as Claude Code would, and checks what it injects: the
# house rules, within the size limit.
. "$(dirname "$0")/lib.sh"

# One home for the limit: Claude Code caps injected hook context at 10,000
# characters. Beyond it the text is cut, so the check fails instead.
HOUSE_RULES_MAX_CHARS=10000

P=$(plugin_dir) || fail "marketplace does not point at a plugin folder"
HOOKS="$P/hooks/hooks.json"
[ -f "$HOOKS" ] || fail "no hooks file at $HOOKS"

cmds=$(jq -r '.hooks.SessionStart[]?.hooks[]? | select(.type == "command") | .command' "$HOOKS")
[ -n "$cmds" ] || fail "no SessionStart command hook declared in hooks.json"

injected=""
while IFS= read -r cmd; do
  out=$(printf '%s' '{"hook_event_name":"SessionStart","source":"startup"}' \
        | CLAUDE_PLUGIN_ROOT="$P" bash -c "$cmd") || fail "SessionStart hook exited non-zero: $cmd"
  injected+=$out
done <<<"$cmds"

[ -n "$injected" ] || fail "SessionStart hook injected nothing"
case "$injected" in *"House rules"*) ;; *) fail "injected text does not contain the house rules";; esac
pass "SessionStart hook injects the house rules"

chars=$(printf '%s' "$injected" | LC_ALL=en_US.UTF-8 wc -m | tr -d ' ')
[ "$chars" -le "$HOUSE_RULES_MAX_CHARS" ] || fail "house rules are $chars characters; the limit is $HOUSE_RULES_MAX_CHARS"
pass "house rules are $chars of $HOUSE_RULES_MAX_CHARS characters"
