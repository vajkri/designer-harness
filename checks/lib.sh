# Shared helpers for the checks. Sourced, not run.
# The marketplace manifest is the one home for where the plugin lives.
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MARKETPLACE_JSON="$REPO_ROOT/.claude-plugin/marketplace.json"

plugin_dir() {
  local src
  src=$(jq -r '.plugins[0].source' "$MARKETPLACE_JSON") || return 1
  (cd "$REPO_ROOT" && cd "$src" && pwd)
}

# Sets P to the plugin folder, or fails the check.
require_plugin_dir() {
  P=$(plugin_dir) || fail "marketplace does not point at a plugin folder"
}

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1" >&2; exit 1; }
