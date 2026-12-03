---
type: llm
---

The designer gave a NotificationBanner.stories.tsx with one story, `export const Default: Story = {};`, and the component's props: `title`, `message` (optional), `variant` ('info' or 'error'), `loading` (optional) and `onClose` (optional).

The reply gives the edge-case states as Storybook stories for that file (new stories, or the whole updated file), in the same style (`export const Name: Story = { args: ... }`), using only those props. The stories include at least: error, loading, long text, and Danish compound words; an empty or minimal state, such as no message, counts as empty. The long-word story uses realistic Danish compound words of the kind a webshop really has, not invented gibberish or "Lorem ipsum".
