#!/bin/bash
# Seam: the skills as files. Each skill stays lean (the team hits usage
# limits) and project-agnostic (ADR-0002). Free, no Claude calls; what a
# skill does is checked by the evals.
. "$(dirname "$0")/lib.sh"

# The one home for these limits.
SKILL_MAX_LINES=80
# Names of projects the harness must not know about. A tripwire, not proof.
PROJECT_NAMES='accelerator'

require_plugin_dir
shopt -s nullglob
skills=("$P"/skills/*/SKILL.md)
[ ${#skills[@]} -gt 0 ] || fail "no skills under $P/skills"

for f in "${skills[@]}"; do
  name=${f#"$P"/skills/}; name=${name%/SKILL.md}
  lines=$(wc -l <"$f" | tr -d ' ')
  [ "$lines" -le "$SKILL_MAX_LINES" ] || fail "$name: SKILL.md is $lines lines; the limit is $SKILL_MAX_LINES (move detail to a referenced file)"
  hits=$(grep -rniE "$PROJECT_NAMES" "$(dirname "$f")") && fail "$name names a project (ADR-0002):
$hits"
  pass "$name: $lines of $SKILL_MAX_LINES lines, no project names"
done
