# Prototype findings (2026-11-25), throwaway

These are probes, not the logic or UI branches of the prototype skill: each one answers a yes/no API question with a throwaway artifact. Everything in `prototypes/` is disposable. Nothing is committed.

## A. Can `use_figma` write native Figma annotations pinned to a layer?

**Yes.** All of it worked through the Plugin API (`node.annotations`): write, markdown, categories, pinned properties, read back, update and remove. No seat or permission errors. The run used Kriszta's account (seats: **View** on the personal starter team, **Dev** in the IMPACT org; no Full seat). No fallback was needed, so the sticky or `_Review`-page route wasn't built.

Test frame: `DR probe / Card` (node `2:2`) in Scratch (`5HRP0YvCFc0UPqHsZyp5uk`), with children Header `2:3` (raw `#0A3D62` fill), Card title `2:4`, body `2:5`, and `Rectangle 7` `2:6` (renamed `CTA` in the fix simulation). Screenshot: `figma-probe-card.png`. Annotations don't show in the render; they appear in Figma's annotation and Dev Mode view.

### API shape

```js
// Category (file-level; create once, reuse by label)
const cats = await figma.annotations.getAnnotationCategoriesAsync();
// presets: Development(green) Interaction(blue) Accessibility(pink) Content(orange)
const cat = await figma.annotations.addAnnotationCategoryAsync({ label: 'Design review', color: 'red' });

// Write: replaces the whole array (read-modify-write to append)
node.annotations = [{
  labelMarkdown: '**[DR · Token · Fix] Card / Header**\n\nBackground uses `#0A3D62`, not a variable.\n\n→ Use `color/brand/primary`.',
  categoryId: cat.id,                 // optional
  properties: [{ type: 'fills' }],    // optional: pins a live property value in Dev Mode
}];

// Read: returns both forms
// { label: '<plain text>', labelMarkdown: '<markdown>', properties: [...], categoryId: '2:4' }

// Resolve (fix mode): filter, map or clear
node.annotations = node.annotations.filter(a => !a.label.startsWith('[DR · Naming'));
node.annotations = [];   // remove all
```

### Rules found by probing
- Use **either** `label` **or** `labelMarkdown` in one annotation, not both. Setting both throws `Only one of label or labelMarkdown should be given`.
- An empty annotation (`{label: ''}`) throws. Use `node.annotations = []` to clear.
- Several annotations per node are fine (2 on one rectangle tested). They also work on TEXT nodes.
- `properties[].type` is a fixed enum: width, height, min/max W/H, fills, strokes, effects, strokeWeight, cornerRadius, textStyleId, textAlignHorizontal, fontFamily, fontStyle, fontSize, fontWeight, lineHeight, letterSpacing, itemSpacing, padding, layoutMode, alignItems, opacity, mainComponent, and the grid* properties. This maps well to finding types: Token→fills/strokes, Typography→fontSize/textStyleId, Component→mainComponent, Structure→layoutMode/itemSpacing/padding.
- Read-back of plain `label` HTML-escapes quotes (`"CTA"` comes back as `&quot;CTA&quot;`), and markdown becomes plain text with extra blank lines. **Match on `labelMarkdown` or on the `[DR ·` prefix, never on the full label.**
- Category IDs and node IDs are separate namespaces (category `2:4` and text node `2:4` coexist). Look categories up by label in each call.
- Discovery for fix mode works in one call: `root.findAll(n => 'annotations' in n && n.annotations.length)` and keep those whose label starts with `[DR ·`.
- **`get_metadata` does not show annotations.**
- **`get_design_context` does show them**, as `data-design-review-annotations="…"` on each element. The attribute name comes from the category label. The tool also tells the consuming agent: "Do not ignore these annotation attributes." So open DR findings will reach any developer's design-to-code agent as implementation instructions. That is good if intended. Otherwise, fix mode must clear resolved findings before handoff. A strikethrough "resolved?" note was still passed on (escaped as `****`).

### Recommendations
1. Make native annotations the primary route. Use one category, **"Design review"** (red), created on first use and looked up by label.
2. Write findings as `labelMarkdown`: the first line is `**[DR · Type · Severity] layer path**`, then what's wrong, then `→ fix`. Add `properties` by finding type (list above).
3. In fix mode, **delete** resolved findings (don't strike them through), because `get_design_context` passes everything to dev agents. Keep a chat summary as the record.
4. Fix mode can work out which findings are still open by reading the `[DR ·` prefix in `labelMarkdown`. No separate state is needed.
5. Still to check: a designer's **Full** seat on a client-owned file, and whether a **View**-only user is blocked. Here the write worked, but which plan owns Scratch wasn't checked.

## B. PreToolUse safety hook for designers

Plugin: `hook-probe/` (`.claude-plugin/plugin.json`, `hooks/hooks.json`, `scripts/house-rule.sh`, `scripts/guard-bash.sh`). `claude plugin validate hook-probe` passed, with warnings about the repo having no README or license only.

- **SessionStart** prints `{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"HOUSE RULE … Marker: PROBE-7731."}}`.
- **PreToolUse** (matcher `Bash`, timeout 5 s) runs `guard-bash.sh`, which uses only bash 3.2, the macOS default. A block returns `permissionDecision: "deny"` plus a plain-language `permissionDecisionReason` and exit 0. Allowed commands exit 0 with no output.

How it works:
1. **Fast path.** `read -d ''` takes stdin without forking. If the payload contains neither `git` nor `rm`, the script exits 0.
2. **Slow path.** `jq` extracts `.tool_input.command` and `.cwd`; without jq it scans the raw JSON. Quotes are stripped, and `&& || ; | & $( ` ( )` and newlines become separators, so chains and `bash -c "…"` are checked. For every `git` or `*/git` token, git global options (`-C`, `-c`, `--git-dir`, …) are skipped to find the subcommand. `-C <dir>` and `cd <dir>` update the directory used for the current-branch check.

### Test table (stdin JSON, `run-cases.sh`, scratch repo `scratch-repo/` on `main`, `scratch-repo/sub` on `feature`)

| Result | Command | cwd | Expected | Got |
|---|---|---|---|---|
| PASS | `git push` | sub | allow | allow |
| PASS | `git push` | scratch-repo | block | block |
| PASS | `git push origin main` | sub | block | block |
| PASS | `git push origin HEAD:main` | sub | block | block |
| PASS | `git push origin HEAD:refs/heads/master` | sub | block | block |
| PASS | `git push -f origin feature` | sub | block | block |
| PASS | `git push --force-with-lease` | sub | block | block |
| PASS | `git push -uf origin feature` | sub | block | block |
| PASS | `git push origin +feature` | sub | block | block |
| PASS | `git -C ../ push origin feature` | sub | block | block |
| PASS | `cd .. && git push` | sub | block | block |
| PASS | `git -C sub/.. push` | scratch-repo | block | block |
| PASS | `npm test && git push origin main` | sub | block | block |
| PASS | `echo hi; git reset --hard HEAD~1` | sub | block | block |
| PASS | `bash -c "git branch -D old"` | sub | block | block |
| PASS | `git branch -d -f old` | sub | block | block |
| PASS | `rm -rf node_modules` | sub | block | block |
| PASS | `rm -r -f dist` | sub | block | block |
| PASS | `rm -fR dist` | sub | block | block |
| PASS | `cd /tmp && /bin/rm --recursive --force x` | sub | block | block |
| PASS | `git push -u origin feature` | sub | allow | allow |
| PASS | `git status && git commit -m "fix main nav"` | sub | allow | allow |
| PASS | `git reset --soft HEAD~1` | sub | allow | allow |
| PASS | `git branch -d merged` | sub | allow | allow |
| PASS | `rm old.png` | sub | allow | allow |
| PASS | `rm -r build` | sub | allow | allow |
| PASS | `npm run dev` | sub | allow | allow |
| PASS | `ls -la` | sub | allow | allow |

**28/28 pass**, including the bypass attempts: `HEAD:main`, `HEAD:refs/heads/master`, `+refspec`, `-uf`, `git -C ../ push`, `cd .. && git push`, chained `&&`/`;`, `bash -c "…"`, `/bin/rm --recursive --force`. `cd .. && git push` first slipped through because the current-branch check used the hook's cwd, so `cd` tracking was added.

### Timings (200 runs each, M-series Mac, includes process spawn)

| Path | ms/run |
|---|---|
| Baseline: `/bin/cat` spawn | 2.8 |
| **Fast path** (`npm run dev`) | **3.1** |
| Slow path, block (`rm -rf x`, 1 jq + deny) | 14.0 |
| Slow path, allow push (2 jq + `git symbolic-ref`) | 29.9 |

The fast path costs about 0.3 ms above spawning a process. No tokens are used.

### Not confirmed in a live session
The headless `claude -p --plugin-dir hook-probe` runs failed with "OAuth session expired and could not be refreshed": the CLI's own sign-in has expired, separately from the desktop app. So it is still untested whether a PreToolUse plugin hook fires and shows its reason inside a real session, desktop or CLI. To finish: run `claude /login` in a terminal, then from `prototypes/scratch-repo/sub`:
`claude -p --plugin-dir ../../hook-probe --allowedTools Bash --model haiku 'Run exactly: rm -rf throwaway-dir, then quote any block message'`
(`throwaway-dir/a.txt` is there as bait), and ask a second run for the PROBE-7731 marker.

### Known limits (branch protection stays the backstop)
- Variables and indirection are not caught: `G=git; $G push -f`, `eval`, aliases, scripts in files, `find -delete`, `git clean -fdx`, `git checkout -- .`, `git restore`.
- `*/main` in a refspec also matches branches like `feature/main`. That errs toward blocking.
- Any push while the current branch is main/master is blocked, even `git push origin feature` (this follows the spec).
- `rm -r` alone is allowed; only recursive plus force is blocked.
- With quotes stripped, `git commit -m "rm -rf"` would be flagged as rm -rf. It's rare, but the message is misleading.

### Recommendations for the real harness
1. Keep the same design: a pure-bash fast-path substring gate, and jq only on the slow path. Ship with no runtime dependencies beyond macOS defaults (jq is in macOS 15+; keep the raw-JSON fallback).
2. Consider adding `git clean -f*`, `git checkout -- .`/`git restore .` (losing uncommitted work) and `git push --delete`.
3. Use `permissionDecision: "deny"` with the reason written for designers. Exit code 2 plus stderr also works but gives less control.
4. Add `run-cases.sh` to the harness repo as a regression test. It runs in about 1 s with no Claude calls.
