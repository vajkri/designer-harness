#!/bin/bash
# Seam: behaviour in real sessions. Runs every eval case under the plugin's
# evals/ folder with `claude plugin eval` (with and without the plugin).
# Uses real model calls, so it costs usage. ./check.sh skips it (SKIP_EVALS=1)
# unless given --evals; run directly, it always runs. Args go to the CLI.
. "$(dirname "$0")/lib.sh"

if [ "${SKIP_EVALS:-0}" = 1 ]; then
  printf '  skip evals (opt in with ./check.sh --evals)\n'
  exit 0
fi

require_plugin_dir
# --no-publish keeps the report on this machine instead of claude.ai.
claude plugin eval "$P" --trust-plugin --no-publish "$@" || fail "evals failed or scored below threshold (report under $P/evals/results/)"
pass "evals pass"
