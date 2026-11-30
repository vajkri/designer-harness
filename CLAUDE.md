# designer-harness

Rules for building the harness. The designer-facing CLAUDE.md we ship lives inside the package, not here.

## Agent skills

### Issue tracker

GitHub Issues on vajkri/designer-harness, run as the vajkri account. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## Releasing

Release steps live in `RELEASING.local.md` at the repo root (gitignored, Kriszta's machine only).
