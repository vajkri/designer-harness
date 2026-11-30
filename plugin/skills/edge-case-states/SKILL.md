---
name: edge-case-states
description: Edge-case states of a component or screen (empty, error, loading, long text, Danish compound words), made as Storybook stories, an HTML sketch or a list for Figma. Use when the designer asks for edge cases, extra states, stress tests with long or real copy, or "what could break" in a design.
---

# Edge-case states

Make the states a developer will otherwise ask about, so the designer can design them now. Deliver them in the form the designer is working in.

## 1. Pick the form

| The designer works in | Deliver |
|---|---|
| Storybook | One story per state, added to the component's story file in its existing style, using only the component's real props. |
| An HTML sketch | One HTML page showing the sketch once per state, side by side and labelled, built from the sketch's own markup. |
| Figma, or nothing built yet | A list to build in Figma: per state, what changes on screen and the exact content to use. No code. |

If the form isn't clear from the request or the files, ask in one question. For code, use the project's tokens and components (for example its existing spinner or skeleton for loading).

## 2. Cover the five states

- **Empty**: no data, zero results, a missing image or optional field.
- **Error**: what failed, in the words a customer would see, and what they can do next.
- **Loading**: what shows while the content is on its way.
- **Long text**: realistic long names, prices, counts and messages; several lines where one was planned.
- **Danish compound words**: single long words that can't wrap at a space, taken from the list below or of the same kind.

Where a state can't happen for this component, say so in one line instead. Use realistic copy everywhere, in the language of the design; placeholder text hides the problems.

## Danish long words

Real words from webshops and self-service sites, longest last within each group:

- **Shop and checkout**: Ordrebekræftelse, Fortrydelsesretten, Betalingsoplysninger, Leveringsbetingelser, Helligdagsåbningstider, Kundeserviceafdelingen, Abonnementsbetingelserne
- **Products**: Kontaktlinsevæske, Gulvvarmetermostat, Vinterdækopbevaring, Opvaskemaskinetabletter
- **Banking, insurance, public**: Børneopsparingskonto, Forsikringsbetingelser, Arbejdsmarkedsuddannelse, Ejendomsvurderingsmeddelelse

Put the long word where it hurts most: a button label, a heading, a tab, a narrow column. Also try one in capitals if the design uses uppercase text, since Æ, Ø and Å make capitals wider.

## 3. Hand it over

Say in one sentence per state what to look for (does it wrap, cut off, push something out of place?), and point out any state that already breaks.
