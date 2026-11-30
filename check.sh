#!/bin/bash
# The one command that checks the harness before a release:
# validation, the house-rules size check, then the evals.
#
#   ./check.sh              everything (evals use real model calls)
#   ./check.sh --no-evals   everything except the evals (free, a few seconds)
#
# Each check is a script in checks/, run in name order. Add a check by
# dropping a new numbered script there.
cd "$(dirname "$0")" || exit 1

case "${1:-}" in
  --no-evals) export SKIP_EVALS=1 ;;
  "") ;;
  *) echo "usage: ./check.sh [--no-evals]" >&2; exit 2 ;;
esac

command -v claude >/dev/null || { echo "claude CLI not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }

failed=()
for check in checks/[0-9]*.sh; do
  echo "== ${check#checks/}"
  bash "$check" || failed+=("${check#checks/}")
done

echo
if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "All checks passed."
