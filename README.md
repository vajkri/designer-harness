# Designer harness

A Claude Code plugin for IMPACT designers who work in the Claude desktop app's **Code** tab. Once installed, it makes Claude work the way a careful frontend colleague would with a designer: plain language, previews of every UI change, asking before commands, branches and pull requests instead of pushing to `main`, design tokens and existing components, and replies in your own language.

The harness knows nothing about any specific project. Each project's own rules (tokens, components, Storybook) still come from that project.

What's inside:

- **House rules**: always on in every session. They live in [`plugin/house-rules.md`](plugin/house-rules.md).
- **Safety hook**: quietly blocks the few commands that could lose work or skip review. Claude then explains in plain words what it did instead, for example opening a pull request. Everything else runs as usual, with no noticeable delay. The list of blocked commands and the hook's known limits are at the top of [`plugin/scripts/safety-hook.sh`](plugin/scripts/safety-hook.sh). GitHub branch protection on each project stays the real backstop.
- **Accessibility check**: ask Claude to check a page, component or Figma layer for accessibility. You get the problems in plain words, the ones that block people first, each with a concrete fix. For a Figma layer, paste its link (this needs the Figma connector). What it checks: [`plugin/skills/accessibility-check/SKILL.md`](plugin/skills/accessibility-check/SKILL.md).
- **Edge-case states**: ask Claude for the edge cases of a component or screen, including real long Danish words. You get them in the form you work in: Storybook stories, an HTML sketch, or a list to build in Figma. Which states: [`plugin/skills/edge-case-states/SKILL.md`](plugin/skills/edge-case-states/SKILL.md).
- More to come: the design review skill.

**Release repository**: `IMPACT-ORG/designer-harness` (placeholder until the IMPACT organisation copy exists). This is the address pilots install from. Everywhere below, "the release repository" means this one.

---

## Install guide (desktop app)

You do this once. It takes about 10 minutes. You need access to the release repository on GitHub. Ask Kriszta if you don't have it.

### 1. Sign in to GitHub once

Claude installs and updates the harness straight from GitHub, using your Mac's GitHub sign-in. That sign-in has to be set up once.

1. Open the **Terminal** app (press ⌘ Space, type *Terminal*, press Return).
2. Paste this line and press Return. It installs GitHub's own sign-in tool (Homebrew must be installed; if it isn't, ask Kriszta):

   ```bash
   brew install gh
   ```

3. Paste this line and press Return, then follow the steps. Choose **GitHub.com**, **HTTPS**, and **Login with a web browser**:

   ```bash
   gh auth login
   ```

4. Paste this line and press Return. It lets Claude use that sign-in for downloads in the background:

   ```bash
   gh auth setup-git
   ```

You can close Terminal now. You won't need it again.

When it works, the last lines look like this, with your own GitHub name:

```text
✓ Authentication complete.
✓ Configured git protocol
✓ Logged in as your-github-name
```

### 2. Add the harness's marketplace

A marketplace is a list of plugins Claude can install. The harness has its own.

1. In the Claude desktop app, open **Settings** → **Customize** → **Plugins**.
2. Click **Add** (top right) and choose **Add marketplace**.
3. Paste the release repository's address, exactly as written at the top of this page, and click **Sync**.

![The Add marketplace dialog with the address filled in](docs/images/add-marketplace.png)

### 3. Install the harness

1. In **Plugins**, find **Designer harness** in the list of available plugins.
2. Click **Install**. Choose to install it for **you** (user), so it works in every project.
3. Start a new session. The house rules are now active.

![Designer harness installed, with the Update button and the on/off switch](docs/images/plugin-installed.png)

To check that it works, start a new session and ask: *"Which house rules are you following?"* Claude should list eight rules, starting with "Plain language and visuals".

### 4. Getting updates

When Kriszta tells you there's a new version, open **Settings** → **Customize** → **Plugins**, open **Designer harness** and click **Update**. Then start a new session.

### See which version you have

Ask Claude in any session: *"Which version of the designer-harness plugin do I have?"* It answers with a version number or a short code of letters and numbers (for example `9f8417d`). Send that to Kriszta when you report a problem.

![Claude answering which version of the plugin is installed](docs/images/ask-version.png)

### Turn the harness off and on

If you think the harness is causing a problem, you can switch it off to compare:

1. In **Settings** → **Customize** → **Plugins**, open **Designer harness**.
2. Switch it **off** with the switch at the top right. Start a new session: Claude now works without the house rules.
3. Switch it **on** again the same way when you're done.

### If something goes wrong

- **The install or update fails, or nothing happens**: the GitHub sign-in usually needs redoing. Repeat step 1.
- **"Repository not found"**: you don't have access to the release repository yet. Ask Kriszta.

---

## Developing the harness

Rules for working on this repo are in [`CLAUDE.md`](CLAUDE.md). Background: [`GLOSSARY.md`](GLOSSARY.md), [`docs/adr/`](docs/adr/), and spec issue #1.

### Layout

```
.claude-plugin/marketplace.json   the marketplace; points at plugin/
plugin/                           the harness plugin (what designers install)
  .claude-plugin/plugin.json      plugin manifest (no version during development)
  house-rules.md                  the house rules, their only home
  hooks/hooks.json                hooks: SessionStart injects the house rules; PreToolUse runs the safety hook
  scripts/house-rules.sh          prints house-rules.md for the SessionStart hook
  scripts/safety-hook.sh          the safety hook; its blocked-command list and known limits live here
  skills/<name>/SKILL.md          one folder per skill
  evals/<case>/                   eval cases for `claude plugin eval`
check.sh                          the one command that checks everything
checks/NN-*.sh                    the individual checks, run in name order
```

### Checking

```bash
./check.sh
```

runs, in order: `claude plugin validate --strict` on the marketplace and the plugin, the house-rules size check (the injected text must stay within Claude Code's limit for hook context; the limit is set in `checks/20-house-rules.sh`), the safety-hook check, and the skills check (each SKILL.md stays short and names no project; both set in `checks/40-skills.sh`). The safety-hook check (`checks/30-safety-hook.sh`) feeds the hook a tool-call payload per case and checks block or allow, with and without `jq`, in throwaway git repos it creates itself. It also checks that each kind of block gives its own reason, and that the fast path costs barely more than starting bash (the limit is set in `checks/30-safety-hook.sh`). It takes one to two seconds and makes no Claude calls, and neither does `./check.sh` as a whole.

The evals are opt-in. They use real model calls (about $5 and 20 minutes for a full run) and need the `claude` CLI to be signed in. Run all of them before every release:

```bash
./check.sh --evals
```

Anything after `--evals` goes to `claude plugin eval`. While working on one case, run only that case, once:

```bash
./check.sh --evals --case replies-in-danish --runs 1
```

The CLI's `--strict` treats "no version" as a warning. Because the harness deliberately has no version during development, the validation check allows that one warning and fails on anything else.

### Adding to the harness

- **A check**: add a numbered script to `checks/` (for example `checks/40-skills.sh`). `check.sh` picks it up. Source `checks/lib.sh` for `plugin_dir`, `pass` and `fail`.
- **A hook**: add it to `plugin/hooks/hooks.json`, with its script in `plugin/scripts/`.
- **A blocked command**: add the rule and its reason to `plugin/scripts/safety-hook.sh` (the reasons are at the top, written for designers: what Claude did instead, in plain words), and add block cases plus allowed look-alikes to `checks/30-safety-hook.sh`. If it can be dodged, add a line to the known limits in the same script.
- **A skill**: add `plugin/skills/<name>/SKILL.md`. Validation and the skills check cover it automatically. Add eval cases for it: one where it should start, one where it shouldn't, and its output format. Run just those cases with `./check.sh --evals --case '<glob>'`.
- **An eval case**: add a folder under `plugin/evals/` with `prompt.md` and `graders/*.md` (`claude plugin eval init --bare <name>`, run from `plugin/`, scaffolds one). The eval check runs every case it finds. To check that a skill starts, or stays out of a request, copy a `uses-*.md` or `skips-*.md` grader from an existing case.
