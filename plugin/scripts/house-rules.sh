#!/bin/bash
# SessionStart hook: injects the house rules into the session.
# A SessionStart hook's plain stdout is added to the session as context,
# so the rules file is printed as is. house-rules.md is their only home.
cat "$(dirname "$0")/../house-rules.md"
