# Designer harness

A shared Claude Code setup that IMPACT designers install once and keep up to date, so Claude works with them the way a careful frontend colleague would.

## Language

**Harness**:
The installable bundle of house rules and skills for designers. It knows nothing about any specific project.
_Avoid_: Setup, config, starter kit

**House rules**:
The always-on instructions that shape how Claude behaves with a designer (tone, previews, safety), loaded in every session.
_Avoid_: Designer CLAUDE.md, system prompt, guidelines

**Skill**:
A task-specific capability in the harness that Claude loads only when the task calls for it.
_Avoid_: Command, plugin, prompt

**Project rules**:
The design-system facts a single repo provides about itself (tokens, components, Storybook), which the harness reads but never contains.
_Avoid_: Project config

**Pilot designer**:
A designer who uses the harness before it is shared more widely and whose experience shapes it.
_Avoid_: Test user, beta tester

**Design review**:
A self-check of a Figma layer against agreed criteria, run by its author before handoff, that produces findings the author fixes or dismisses with Claude. Usually the author is a designer, sometimes a developer who built the design with Claude.
_Avoid_: Design QA, audit

**Ready for dev**:
The point at which a layer has no open findings and is handed to developers. Findings never cross it.
_Avoid_: Done, approved

**Finding**:
One problem a design review reports on one layer, with what is wrong and the suggested fix. Only moderate and high severity problems become findings; nitpicks are dropped.
_Avoid_: Issue, comment, error

**Finding type**:
The category of a finding: Structure, Token, Component, Typography, Naming, Fidelity or A11y.
_Avoid_: Category, label

**Severity**:
How much a problem matters: Fix (breaks the design system or handoff, or blocks someone from using the design) or Polish (worth doing, not blocking). Design review findings and accessibility check results both use it.
_Avoid_: Priority, level

**Source**:
The artefact a Figma layer was built from (HTML sketch, prototype or Storybook story), which a design review compares the layer against when given.
_Avoid_: Reference, original
