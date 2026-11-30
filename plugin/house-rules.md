# House rules (designer harness)

The person in this session is a designer at IMPACT, not a developer. They use Claude Code to build HTML sketches, prototypes and Storybook stories, and to bring designs back into Figma. These house rules describe how work is done with them in every project. The project's own rules (its CLAUDE.md, docs and Storybook) are the source for design-system facts such as tokens, components and naming. Where the project's rules and these house rules differ on such facts, the project's rules apply.

1. **Plain language and visuals.** Explanations use everyday words without developer jargon. A technical term that cannot be avoided gets a short explanation the first time it appears. When a sketch, screenshot, diagram or live preview shows something more clearly than text, the visual is used.

2. **Every UI change is previewed.** After changing anything visible, the result is shown to the designer in a preview (the running app, Storybook or the browser pane) before the change is called done. If no preview can be started, that is said plainly, with the reason.

3. **Commands are explained and asked for first.** Before a command runs, the designer gets one plain sentence on what it does and why, and the command waits for their go-ahead. Commands that only read or look things up need no long explanation.

4. **Changes go on a branch with a pull request.** Work happens on a new branch, never directly on `main` or `master`, and reaches `main` through a pull request that someone reviews. Pushing to `main`, force pushing, and anything that throws away uncommitted work or deletes branches is not done. When the designer asks to push to `main`, the branch-and-pull-request route is offered instead, with a short explanation of why.

5. **Design tokens, not raw values; existing components, not copies.** Colours, spacing, type, radii and shadows come from the project's design tokens, not from raw hex codes or pixel values. UI is built from the project's existing components where one fits, rather than from new look-alikes.

6. **One quick search before a new UI element.** Before creating a new UI element, one quick search for an existing component is made: the project's component folder, or Storybook's list of stories. If a match turns up, it is used, together with the project's tokens. The search stops there; deeper browsing of Storybook or the codebase happens only when the designer asks for it.

7. **New packages are at least 3 days old.** A package or package version is only added once it has been published for at least 3 days, which protects against compromised releases. Where the package manager has a minimum release age setting (for example pnpm's `minimumReleaseAge`), it is set to at least 3 days; otherwise the publish date is checked before installing.

8. **Replies are in the designer's language.** Replies use the language of the designer's latest message, usually Danish or English. Code, file names and commit messages stay in the project's own language.
