# Designer-aimed Claude skills: landscape and candidates

Researched 2026-11-25. "Last push" is the last push to any branch (GitHub API), not a release. SKILL.md contents of community repos were not read, so quality is UNCONFIRMED. Items marked UNCONFIRMED were not verified in primary sources.

## 1. What exists

**Anthropic official**
- **frontend-design** (plugin in [claude-plugins-official](https://github.com/anthropics/claude-plugins-official), last commit 2026-10-26; a same-named skill sits in [anthropics/skills](https://github.com/anthropics/skills)): aesthetic and typography guidance for building UI. It is not design review. The marketplace repo is Apache-2.0 (48.2k stars); per-plugin licence is UNCONFIRMED.
- The `plugins/` and `external_plugins/` listings of claude-plugins-official contain no accessibility, UX-writing, design-review, Figma or Storybook plugin ([plugins](https://api.github.com/repos/anthropics/claude-plugins-official/contents/plugins), [external](https://api.github.com/repos/anthropics/claude-plugins-official/contents/external_plugins)).
- anthropics/skills (last push 2026-11-16; many skills Apache-2.0, per-skill licence UNCONFIRMED) has brand-guidelines, canvas-design, theme-factory, web-artifacts-builder and webapp-testing. None is a11y, UX writing or critique.

**Figma**
- Figma plugin for Claude Code bundles the MCP server config plus Figma's skills; install command `claude plugin install figma@claude-plugins-official` ([help article](https://help.figma.com/hc/en-us/articles/39166810751895), undated). I did not find it in the marketplace listings, so how it is hosted is UNCONFIRMED.
- [figma/mcp-server-guide](https://github.com/figma/mcp-server-guide): 2.2k stars, last push 2026-11-24 (skills updated to 2.2.239), licence UNCONFIRMED. 18 skills including figma-use, figma-code-connect, figma-design-to-code, figma-generate-design, figma-generate-library, figma-spec.
- **figma-use** is mandatory before any `use_figma` call. It covers Plugin API rules (variable scopes, auto layout, components, fonts) and has no review guidance ([SKILL.md](https://raw.githubusercontent.com/figma/mcp-server-guide/HEAD/skills/figma-use/SKILL.md)).

**Community (all MIT unless stated)**

| Repo | Stars | Last push | Content |
|---|---|---|---|
| [Owl-Listener/designer-skills](https://github.com/Owl-Listener/designer-skills) | 3.5k | 2026-11-19 | design-systems, visual-critique, ui-design, ux-strategy, design-ops, prototyping-testing, interaction-design |
| [plugin87/ux-ui-agent-skills](https://github.com/plugin87/ux-ui-agent-skills) | 3.2k | 2026-11-18 | 26 skills: DTCG tokens, WCAG audit, design review, UX writing. Created 2026-03 |
| [cuellarfr/design-skills](https://github.com/cuellarfr/design-skills) | 134 | 2026-09-30 | accessibility-audit, design-critique (Nielsen), ux-writing, design-systems, ux-research |
| [szilu/ux-designer-skill](https://github.com/szilu/ux-designer-skill) | 101 | 2026-11-15 | one skill: WCAG 2.2 AA, UX writing, design systems |
| [tommyjepsen/awesome-ux-skills](https://github.com/tommyjepsen/awesome-ux-skills) | 328 | 2026-08-10 | small focused skills; **no licence declared, don't copy** |

Star counts are high for 2026 and were not checked for organic growth. Vet contents before copying, and treat installing third-party skills as a supply-chain decision.

## 2. Prior art for the Figma design-review skill

- **No official "AI-ready file" checklist exists.** Closest is [MCP server best practices](https://help.figma.com/hc/en-us/articles/34855090823063-MCP-server-best-practices) (undated): repeating elements as components, Code Connect, variables for spacing/colour/radius/typography, rename default layers ("Frame1268"), auto layout and no absolute positioning, annotations for hidden behaviour, Dev Resources. It says nothing on text styles or detached instances; those checks would be ours.
- **MCP read tools** ([tools](https://developers.figma.com/docs/figma-mcp-server/tools-and-prompts/)): `get_design_context`, `get_metadata` (XML outline), `get_screenshot`, `get_variable_defs`, `search_design_system`, `get_libraries`, `get_code_connect_map`, `get_comments` (remote server only, read-only).
- **MCP write tools:** `use_figma` (create/edit/delete/inspect nodes in Design, FigJam, Slides, Specs files), `html_to_figma`, `generate_figma_design`, `send_code_to_figma`, `create_new_file`, `upload_assets`, Code Connect mapping tools. Canvas writes need the remote server and a Full seat, and are free during the beta ([docs](https://developers.figma.com/docs/figma-mcp-server/)).
- **Comments:** the docs list no tool that posts a comment. Posting needs the REST API, `POST /v1/files/:file_key/comments`, scope `file_comments:write`, body `message` plus optional `comment_id` and `client_meta` ([comments endpoints](https://developers.figma.com/docs/rest-api/comments-endpoints/)). Whether `use_figma` could create comment-like annotation nodes is UNCONFIRMED.
- **Consequence:** v1 review should report in the chat thread. Figma comments mean a personal access token with `file_comments:write` per designer, gated behind approval before posting.

## 3. Candidate skills beyond the v1 three (ranked)

| # | Skill | Purpose and value | Reuse or write | Effort |
|---|---|---|---|---|
| 1 | **Design-system/token audit** | Flags raw values vs variables, detached instances, off-system components, using `get_variable_defs` and `search_design_system`. High: the most common Figma/code drift. | Write thin own skill on Figma tools; borrow checklists from Owl-Listener/plugin87 | M |
| 2 | **Danish UX copy review** | Microcopy tone, terminology, compound words, formality. Differentiator; nothing found for Danish. | Write (reference cuellarfr `ux-writing`, MIT) | M |
| 3 | **Design critique (heuristics)** | Nielsen-style critique of a screenshot or link, structured findings. Fast value for pilots. | Adapt cuellarfr `design-critique` / Owl `visual-critique` (MIT, attribute) | S |
| 4 | **Responsive/breakpoint check** | Screenshots at set viewports, flags breakage. No skill found. | Write; use playwright / webapp-testing | M |
| 5 | **Dev handoff / spec writer** | Turns a frame into a spec: states, tokens, behaviour, annotations. | Reuse Figma `figma-spec` / `figma-design-to-code` | S |
| 6 | **Storybook story/state check** | Generate or check stories, run a11y tests through the Storybook MCP. Fits the Accelerator design system. | Reuse Storybook MCP (preview status, API may change) plus a short wrapper skill | S–M |
| 7 | **Sketch-to-Figma round-trip** | Push an HTML sketch/prototype into Figma cleanly (auto layout, variables) via `html_to_figma`/`use_figma`. | Write on top of `figma-use` (required dependency) | L |

Ranking rationale: 1–3 are directly useful in the pilot with little tooling; 4–6 depend on extra tools (Playwright, Storybook MCP); 7 is the hardest and overlaps with the v1 review skill.

## Recommendations

- Depend on Figma's official skills (figma-use is required) and the Storybook MCP rather than copying them.
- Copy/adapt MIT-licensed content only with attribution; skip repos with no licence.
- Write ourselves: Figma file-hygiene review, edge-case states, Danish content checks.

## Open unknowns

- Hosting and licence of the Figma plugin and of the Figma skills repo (API shows null).
- Quality of the community SKILL.md files (unread).
- Whether `use_figma` can create comments or annotations.
- Whether designers' Figma seat type allows canvas writes (Full seat required).
