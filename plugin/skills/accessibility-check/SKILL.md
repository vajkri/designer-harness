---
name: accessibility-check
description: Accessibility check of a page, component or Figma layer for contrast, focus order, alt text and touch-target size. Use when the designer asks to check accessibility (a11y, WCAG, tilgængelighed), contrast or readability, keyboard use, screen readers, alt text or tap-target size.
---

# Accessibility check

Check one page, component or Figma layer against the four checks below, then report the problems in plain language, most serious first, each with one concrete fix.

## 1. Look at the real thing

- **Figma link**: use the Figma MCP. `get_screenshot` to see the layer, `get_metadata` for layer order and sizes, `get_variable_defs` for the exact colours. If the Figma MCP isn't connected, say so and ask for a screenshot or the code instead.
- **Running page or Storybook story**: open it in the preview or browser pane, read the page structure, and tab through it.
- **Code or a pasted snippet**: read it, including the styles that set colours and sizes.

Read the project rules (CLAUDE.md, tokens, components) when the project has them, so fixes name the project's own tokens and components.

## 2. Run the four checks

Measure, don't eyeball: compute contrast ratios from the actual colour values and sizes from the actual dimensions.

| Check | Fix (someone is blocked; fails WCAG 2.2 AA) | Polish (works, but hard for some people) |
|---|---|---|
| **Contrast** | Text below 4.5:1 (3:1 for large text: 24px, or 19px bold). Icons, input borders and focus rings below 3:1 against what's next to them. | Text that only just passes on a busy background or image. |
| **Focus order** | Something clickable can't be reached or used with the keyboard (e.g. a clickable `div` instead of a button or link). No visible focus style. Focus jumps around against the reading order. | Focus style that's hard to spot. |
| **Alt text** | An image that carries meaning has no alt text. An icon-only button has no name. | Alt text that repeats nearby text or says "image of". Decorative images that should have empty alt (`alt=""`). |
| **Touch target** | Tap area under 24 × 24 px with neighbours closer than 24 px. | Icon-only control with a tap area under 44 × 44 px. |

Skip what WCAG exempts: disabled controls, logos, and text in purely decorative images. For a Figma layer, check focus order by the layer order and whether focus states exist, and give alt text as a note for the developers.

The report covers these four checks only. Every item in it is a problem you measured or saw that stops or slows down someone seeing, reaching or using the design. Whatever passes, even narrowly, goes on the Passed line. Whatever you couldn't check (say, a colour inside an image file) goes on a Not checked line.

## 3. Report

Write for a designer. Explain "contrast ratio" and any other term the first time it appears. Describe each problem and fix in design words, without code: you make the code changes yourself if the designer accepts. Fix items come first, then Polish. One line per problem:

```
**Fix**
1. **Contrast** · Delivery note under the price: pale grey on white is hard to read (2.6:1, needs 4.5:1). → Use the project's secondary text token, or #767676 or darker.
2. **Alt text** · Close icon in the banner: a screen reader (software that reads the page aloud) only says "button". → Give it the name "Close message".

**Polish**
3. **Touch target** · Close icon: 20 × 20 px is fiddly to tap. → Make the tap area 44 × 44 px, keeping the icon size.

Passed: heading contrast, keyboard access to the main button.
Not checked: the colour of the arrow icon, which is inside its image file.
```

Each fix is something the designer can act on now: a token or component from the project when one fits, otherwise an exact value, size or alt text. With nothing to report, say it passed the four checks. End with the Passed and Not checked lines and an offer to make the fixes.
