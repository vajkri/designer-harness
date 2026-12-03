#!/bin/bash
# The one command that checks the harness. Evals are opt-in because they
# use real model calls; run them before every release.
#
#   ./check.sh                        every check except the evals (free, a few seconds)
#   ./check.sh --evals [eval args]    also the evals; extra args go to
#                                     `claude plugin eval` (e.g. --case replies-in-danish)
#
# Each check is a script in checks/, run in name order. Add a check by
# dropping a new numbered script there.
cd "$(dirname "$0")" || exit 1

usage="usage: ./check.sh [--evals [claude plugin eval args...]]"
case "${1:-}" in
  --evals) shift ;;
  "") export SKIP_EVALS=1 ;;
  *) echo "$usage" >&2; exit 2 ;;
esac

command -v claude >/dev/null || { echo "claude CLI not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }

failed=()
for check in checks/[0-9]*.sh; do
  echo "== ${check#checks/}"
  bash "$check" "$@" || failed+=("${check#checks/}")   # only the eval check reads args
done

echo
if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "All checks passed."
