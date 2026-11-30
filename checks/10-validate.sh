#!/bin/bash
# Seam: the plugin as a whole. Both manifests pass `claude plugin validate
# --strict`, and the plugin manifest has no version during development.
#
# The CLI's --strict counts "No version specified" as a warning, but the
# harness deliberately has no version during development (every commit is
# an update; see RELEASING.local.md). So in development that one warning is
# allowed and nothing else is. Set RELEASE=1 to require a version and a
# fully clean --strict run.
. "$(dirname "$0")/lib.sh"

# Prints every error and warning that is not the accepted "no version" one.
unexpected_findings() {
  jq -r --arg release "${RELEASE:-0}" '
    [.. | objects | (.errors? // empty), (.warnings? // empty) | .[]]
    | map(select(
        ($release != "1"
         and ((.path // "") | test("version$"))
         and ((.message // "") | startswith("No version specified")))
        | not))
    | .[] | "\(.path): \(.message)"'
}

validate() {  # $1 = label, $2 = path
  local out
  out=$(claude plugin validate --strict --json "$2" 2>/dev/null) && { pass "$1 validates (--strict)"; return; }
  [ -n "$out" ] || { claude plugin validate --strict "$2"; fail "$1: validate did not run"; }
  local bad
  bad=$(printf '%s' "$out" | unexpected_findings)
  if [ -n "$bad" ]; then
    printf '%s\n' "$bad" >&2
    fail "$1 does not validate (--strict)"
  fi
  pass "$1 validates (--strict; only the accepted no-version warning)"
}

[ -f "$MARKETPLACE_JSON" ] || fail "marketplace manifest missing: $MARKETPLACE_JSON"
validate "marketplace manifest" "$REPO_ROOT"

require_plugin_dir
validate "plugin" "$P"

has_version=$(jq 'has("version")' "$P/.claude-plugin/plugin.json")
if [ "${RELEASE:-0}" = 1 ]; then
  [ "$has_version" = true ] || fail "RELEASE=1 but plugin.json has no version"
  pass "plugin.json has a version (release)"
else
  [ "$has_version" = false ] || fail "plugin.json has a version; leave it out during development (see RELEASING.local.md)"
  pass "plugin.json has no version (development)"
fi
