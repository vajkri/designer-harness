#!/bin/bash
# PROTOTYPE: injects one house rule as session context.
printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"HOUSE RULE (hook-probe): Never push to main or master; always work on a branch and open a pull request. Marker: PROBE-7731."}}'
