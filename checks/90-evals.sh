#!/bin/bash
# Seam: behaviour in real sessions. Runs every eval case under the plugin's
# evals/ folder with `claude plugin eval` (with and without the plugin).
# Uses real model calls, so it costs usage; skip with SKIP_EVALS=1.
. "$(dirname "$0")/lib.sh"

if [ "${SKIP_EVALS:-0}" = 1 ]; then
  printf '  skip evals (SKIP_EVALS=1)\n'
  exit 0
fi

P=$(plugin_dir) || fail "marketplace does not point at a plugin folder"
# --no-publish keeps the report on this machine instead of claude.ai.
claude plugin eval "$P" --trust-plugin --no-publish "$@" || fail "evals failed or scored below threshold (report under $P/evals/results/)"
pass "evals pass"
