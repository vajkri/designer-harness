# Designer harness

A Claude Code plugin for IMPACT designers who work in the Claude desktop app's **Code** tab. Once installed, it makes Claude work the way a careful frontend colleague would with a designer: plain language, previews of every UI change, asking before commands, branches and pull requests instead of pushing to `main`, design tokens and existing components, and replies in your own language.

The harness knows nothing about any specific project. Each project's own rules (tokens, components, Storybook) still come from that project.

What's inside:

- **House rules**: always on in every session. They live in [`plugin/house-rules.md`](plugin/house-rules.md).
- **Safety hook**: quietly blocks the few commands that can lose work or skip review (pushing to `main`, force pushing, deleting branches, throwing away uncommitted changes, `rm -rf`). Claude then explains in plain words what it did instead, for example opening a pull request. Everything else runs as usual, with no noticeable delay. The list of blocked commands and the hook's known limits are at the top of [`plugin/scripts/safety-hook.sh`](plugin/scripts/safety-hook.sh). GitHub branch protection on each project stays the real backstop.
- More to come: three skills (accessibility check, edge-case states, design review).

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

> _Screenshot placeholder: Terminal after `gh auth login` says "Logged in as …"._

### 2. Add the harness's marketplace

A marketplace is a list of plugins Claude can install. The harness has its own.

1. Open the Claude desktop app and go to the **Code** tab.
2. Click **+** next to the message box, then **Plugins** → **Manage plugins**.
3. Open **Marketplaces** and choose **Add marketplace**.
4. Type the release repository's address, exactly as written at the top of this page, and confirm.

> _Screenshot placeholder: the Add marketplace field with the address filled in._

### 3. Install the harness

1. In **Manage plugins**, find **designer-harness** in the list of available plugins.
2. Click **Install**. Choose to install it for **you** (user), so it works in every project.
3. Start a new session. The house rules are now active.

> _Screenshot placeholder: designer-harness shown as installed._

To check that it works, start a new session and ask: *"Which house rules are you following?"* Claude should list eight rules, starting with "Plain language and visuals".

### 4. Turn on automatic updates

Claude doesn't update plugins from this kind of marketplace on its own until you switch it on. Do this once:

1. In **Manage plugins**, open **Marketplaces**.
2. Select **designer-harness**.
3. Turn on **Auto-update**.

From then on, new versions arrive by themselves a few minutes after you start a session. Start a new session to use them.

> _Screenshot placeholder: the Auto-update switch turned on._

### See which version you have

In **Manage plugins**, open **designer-harness**. It shows a version number, or a short code made of letters and numbers (for example `a1b2c3d`). Send that to Kriszta when you report a problem.

> _Screenshot placeholder: the plugin's details with the version or code highlighted._

### Turn the harness off and on

If you think the harness is causing a problem, you can switch it off to compare:

1. In **Manage plugins**, find **designer-harness**.
2. Switch it **off**. Start a new session: Claude now works without the house rules.
3. Switch it **on** again the same way when you're done.

> _Screenshot placeholder: the on/off switch for designer-harness._

### If something goes wrong

- **The install or update fails, or nothing happens**: the GitHub sign-in usually needs redoing. Repeat step 1.
- **"Repository not found"**: you don't have access to the release repository yet. Ask Kriszta.

---

## Release process (for Kriszta)

- **Develop** on `vajkri/designer-harness`. Nothing here reaches pilots.
- **Release** by pushing to the release repository. Pilots get exactly what is pushed there, nothing else. The first time, create the release repository as a copy of this one in the IMPACT GitHub organisation, then add it as a second remote:

  ```bash
  git remote add impact git@github.com:IMPACT-ORG/designer-harness.git
  ```

  Each release after that:

  ```bash
  ./check.sh && git push impact main
  ```

- **No `version` during development.** `plugin/.claude-plugin/plugin.json` has no `version`, so every commit counts as a new version, and the plugin's details show the commit's short code. Because pilots only see what is pushed to the release repository, that push already controls what pilots get.
- **When to set `version`**: once you want named releases (for example `1.0.0` when the pilot ends and the harness is shared more widely), or once the release repository receives commits that shouldn't reach pilots straight away. With a `version` set, pilots get **nothing** new until you raise it, so raise it in every release. Check a versioned release with `RELEASE=1 ./check.sh`; `claude plugin tag plugin` can then tag it.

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
  evals/<case>/                   eval cases for `claude plugin eval`
check.sh                          the one command that checks everything
checks/NN-*.sh                    the individual checks, run in name order
```

### Checking

```bash
./check.sh
```

runs, in order: `claude plugin validate --strict` on the marketplace and the plugin, the house-rules size check (the injected text must stay within Claude Code's limit for hook context; the limit is set in `checks/20-house-rules.sh`), the safety-hook check, and the evals. The safety-hook check (`checks/30-safety-hook.sh`) feeds the hook a tool-call payload per case and checks block or allow, with and without `jq`, in throwaway git repos it creates itself. It also checks that each kind of block gives its own reason, and that the fast path costs at most 1 ms more than starting bash. It takes about a second and makes no Claude calls. The evals use real model calls (about $1 per full run) and need the `claude` CLI to be signed in. For a free check in a few seconds, skip them:

```bash
./check.sh --no-evals
```

To run one eval case once while working on it:

```bash
./checks/90-evals.sh --case replies-in-danish --runs 1
```

The CLI's `--strict` treats "no version" as a warning. Because the harness deliberately has no version during development, the validation check allows that one warning and fails on anything else.

### Adding to the harness

- **A check**: add a numbered script to `checks/` (for example `checks/40-skills.sh`). `check.sh` picks it up. Source `checks/lib.sh` for `plugin_dir`, `pass` and `fail`.
- **A hook**: add it to `plugin/hooks/hooks.json`, with its script in `plugin/scripts/`.
- **A blocked command**: add the rule and its reason to `plugin/scripts/safety-hook.sh` (the reasons are at the top, written for designers: what Claude did instead, in plain words), and add block cases plus allowed look-alikes to `checks/30-safety-hook.sh`. If it can be dodged, add a line to the known limits in the same script.
- **A skill**: add `plugin/skills/<name>/SKILL.md`. Validation covers it automatically.
- **An eval case**: add a folder under `plugin/evals/` with `prompt.md` and `graders/*.md` (`claude plugin eval init --bare <name>`, run from `plugin/`, scaffolds one). The eval check runs every case it finds.
