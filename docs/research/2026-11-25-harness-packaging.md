# Packaging and distributing the designer harness

Researched 2026-11-25. Claude Code docs are undated; version notes are the "requires vX" lines they carry. Items marked UNCONFIRMED were not found in primary sources. IMPACT-internal findings (item 6) are from Junedesk and the vault.

## 1. What a plugin can contain; always-on instructions

- A plugin can ship skills, commands (legacy), agents, hooks (`hooks/hooks.json`), MCP servers (`.mcp.json`), LSP servers, output styles, themes, workflows, monitors and `bin/` executables. Only `name` is required in `.claude-plugin/plugin.json`. ([manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference.md), [components](https://code.claude.com/docs/en/plugins/components.md))
- **A plugin cannot ship a user CLAUDE.md.** A root `CLAUDE.md` in a plugin is not loaded; `plugin validate` warns about it. The docs point to skills instead. (manifest reference, components)
- **Skills are not always-on.** Only the description sits in context; the body loads on a match.
- **SessionStart hook works.** stdout or `hookSpecificOutput.additionalContext` is injected before the first prompt. It fires on startup, resume, clear, compact and fork. The cap is 10,000 chars per field. The docs advise factual wording, since imperative system-style text can trigger prompt-injection defenses. ([hooks](https://code.claude.com/docs/en/hooks.md), components "When plugin hooks fire")
- **Output style:** plugins can ship `output-styles/<name>.md`, shown as `<plugin>:<name>`. Whether a plugin can activate one by default is UNCONFIRMED.
- **Plugin `settings.json`:** the docs quoted in [anthropics/claude-code#65513](https://github.com/anthropics/claude-code/issues/65513) say only the `agent` and `subagentStatusLine` keys are supported, and other keys are silently ignored. A request to widen this was closed as not planned (July 2026). The `agent` key reportedly runs one of the plugin's agents as the main thread, which would make its prompt a rules carrier. That is from the issue only, not the official docs, and is unverified. Per the [platform-support table](https://claude.com/docs/plugins/platform-support), `settings` loads in Claude Code only.
- **Verdict:** from a plugin, the dependable always-on carrier is a SessionStart hook (max 10k chars). The only real CLAUDE.md equivalents sit outside plugins: `~/.claude/CLAUDE.md`, or the managed CLAUDE.md / `claudeMd` managed-settings key ([memory](https://code.claude.com/docs/en/memory.md)).

## 2. Permissions and deny rules

- Plugins cannot ship `permissions`. They can only block actions with PreToolUse hooks (JSON `permissionDecision: "deny"` plus a reason, or exit 2). ([hooks](https://code.claude.com/docs/en/hooks.md)) Plugin agents also ignore `permissionMode`, `hooks` and `mcpServers` frontmatter. (components)
- Managed settings can enforce. They sit above user, project and local settings, so `permissions.deny` cannot be overridden. ([settings](https://code.claude.com/docs/en/settings.md), [managed settings](https://code.claude.com/docs/en/managed-settings.md)) `allowManagedPermissionRulesOnly` is also available.
- Managed CLAUDE.md lives at `/Library/Application Support/ClaudeCode/CLAUDE.md` on macOS, next to `managed-settings.json`. Users cannot exclude it. Delivery can be via server-managed settings (admin console, Owner role, Team/Enterprise), MDM, or file. The desktop app reads these sources. ([server-managed](https://code.claude.com/docs/en/server-managed-settings.md))
- A "no push to main" rule as a deny pattern is coarse (`Bash(git push*)`). A branch-aware PreToolUse hook is finer, but a user can disable it unless it is delivered via managed settings. Whether IMPACT's plan supports server-managed settings is UNCONFIRMED.

## 3. Private GitHub marketplace

- Install is `/plugin marketplace add owner/repo`. Claude Code uses the user's existing git credentials and never prompts. ([host-marketplace](https://code.claude.com/docs/en/plugins/host-marketplace.md), [install](https://code.claude.com/docs/en/plugins/install.md))
  - Shorthand probes SSH first, then HTTPS. `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` forces HTTPS.
  - HTTPS needs a stored credential helper (`gh auth login`, then `gh auth setup-git`). SSH needs an unprompted key.
  - `GH_TOKEN` alone does not authenticate background updates; it works only through a credential helper.
- **Auto-update is off by default** for third-party marketplaces. Users toggle it under `/plugin` > Marketplaces, or an admin sets `autoUpdate: true` in managed `extraKnownMarketplaces`. When on, it refreshes after a random delay of up to 10 minutes after the first message. Failed credentials fail quietly and the old checkout stays. ([loading](https://code.claude.com/docs/en/plugins/loading.md))
- **Version vs SHA:** `plugin.json` version wins, then the marketplace entry version, then the commit SHA. If you set `version`, users get nothing until you bump it. Omit it to track every commit.
- **Project `.claude/settings.json`:** `extraKnownMarketplaces` registers a marketplace only after the user accepts the workspace trust dialog. `enabledPlugins` does not install anything; each user still runs `claude plugin install <name>@<marketplace> --scope project` once per clone. ([org](https://code.claude.com/docs/en/plugins/org.md))
- **Fully automatic path:** managed settings with `extraKnownMarketplaces` + `enabledPlugins` register, install and enable at the next session start, and users cannot disable them. User-scope `enabledPlugins` also fetches external plugins (loading).
- `/plugin` shows a security note that plugins can run hooks and MCP servers. Managed `pluginTrustMessage` appends text to it.

## 4. Desktop app Code tab

- Yes. "+" > Plugins / Manage plugins gives a plugin browser with user, project and local scope. It applies to local and SSH sessions, not cloud or WSL. ([desktop](https://code.claude.com/docs/en/desktop.md), install)
- Terminal, desktop and the VS Code extension read the same settings files, so a user-scope install in one shows in the others. Desktop has no `/config`; settings are edited via files. ([settings](https://code.claude.com/docs/en/settings.md))
- Hooks in the Code tab are UNCONFIRMED. The docs say plugins work "as in the CLI", but there is no explicit hooks statement.

## 5. claude.ai Team/Enterprise catalog

- Owners (and roles with Libraries permission) manage Organization settings > Plugins & skills. They can add plugins by upload, in-browser creation, or sync from a private/internal GitHub or GitLab repo. Availability per plugin is Not available / Available to install / Installed by default / Required, with per-group overrides on Enterprise. ([admin](https://claude.com/docs/plugins/admin.md), [org-sync](https://claude.com/docs/plugins/org-sync.md))
- Members need no repo access, because sync goes through the Claude GitHub App. Sync runs on push to the default branch (webhook) or on Re-sync. Tags are not read. ([org-rollout](https://claude.com/docs/plugins/org-rollout.md))
- **Reach:** chat and Cowork use the account's plugins. Claude Code gets them as `<name>@synced` in terminal sessions signed in with claude.ai on v2.1.273+, synced in the background (`/reload-plugins` to apply). No sync with API-key auth or bare mode. Chat ignores agents, hooks, local MCP, LSP, output styles and `settings`. ([loading](https://code.claude.com/docs/en/plugins/loading.md), [platform support](https://claude.com/docs/plugins/platform-support))
- Whether the desktop Code tab does terminal-style sync is UNCONFIRMED. The doc names Cowork, cloud and terminal sessions only.
- **Organization instructions:** Owners and Primary Owners set them, 3,000-char limit, up to an hour to apply, "across Claude products". ([support article](https://support.claude.com/en/articles/14546867-set-organization-instructions)) It does not mention Claude Code, so reach into Code is UNCONFIRMED.

## 6. IMPACT-internal (Junedesk, vault `topics/AI.md`)

- The vault log for 2026-10-27 says IMPACT announced AI tracks: offerings, new agreements, a leadership group, skill group sub-tracks, a skill hub and more connectors, with organic exploration staying the main track. The source is a Slack thread (not opened): `https://impactbydigital.slack.com/archives/C7UTGBKA4/p1793085188645509`.
- Junedesk `content_search` found no page on a skill hub, skill group or skill marketplace. It does list:
  - "Claude Connectors" (shared MCP connectors).
  - "Tools & Software Catalogue": product owner for Claude is René Godsk Vutborg.
  - Acceptable Use Policy v3.07, section 24, on Claude use.
  - "Collaborating with co-workers in Claude": two Team subscriptions of ~150 users each, because Enterprise would cost about 5M DKK/year more. A claude.ai org catalog would therefore reach only one subscription's users per publish.
- Design Team community: managed by Daniel Doktor and Anders Bom. The AI forum is managed by Torsten Boye.
- Owner of a skill hub: unknown.

## 7. Validate and test

- `claude plugin validate <path>` checks `plugin.json` and `marketplace.json`: JSON syntax, required fields, name rules, paths, frontmatter, hooks and `.mcp.json` (v2.1.281+). `--strict` fails on warnings. It does not read `.lsp.json`. ([manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference.md), [create](https://code.claude.com/docs/en/plugins/create.md))
- `claude plugin eval .` (v2.1.269+) runs cases in `evals/` (prompt plus regex, tool_used or LLM-rubric graders) in fresh non-interactive sessions, with and without the plugin, 3 runs by default. It costs real model usage. `eval init` scaffolds cases. Flags include `--threshold`, `--runs`, `--max-cost-usd` and `--trust-plugin` (CI). ([plugin-evals](https://code.claude.com/docs/en/plugin-evals.md))
- Whether SessionStart context fires under eval is UNCONFIRMED.

## Implications for the designer harness

- Ship a plugin (skills + a SessionStart hook for house rules). Do not rely on a plugin CLAUDE.md; it is ignored.
- Keep the SessionStart rules under 10k chars and phrase them factually.
- For hard rules (deny `git push` to main, forced install, auto-update), only managed settings are binding. A hook-only guard can be disabled by the user.
- Private GitHub marketplace means each designer needs working git credentials (`gh auth login` + `gh auth setup-git`). That is the main friction for non-developers.
- Alternative that avoids git for designers: claude.ai org sync (members need no repo access). Check it reaches the desktop Code tab, and that IMPACT's two subscriptions each get it.
- Auto-update is off by default for third-party marketplaces; either set it in managed settings or have designers toggle it once.
- Omit `version` in `plugin.json` so every commit is an update; bump it only for controlled releases.
- Validate with `claude plugin validate --strict` in CI; add a few `plugin eval` cases for the skills.
- Check with IMPACT's AI/IT owners (René Godsk Vutborg, the 2026-10-27 skill hub track) before building a parallel channel.

## Open unknowns

- Do plugin hooks fire in the desktop Code tab?
- Does the claude.ai org catalog (`@synced`) reach the desktop Code tab?
- Do organization instructions reach Claude Code?
- Does IMPACT's Team plan include server-managed settings?
- Can a plugin default an output style, and does plugin `settings.json` `agent` work as a rules carrier?
- What the skill hub is, and who owns it (Slack thread unread).
