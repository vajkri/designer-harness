---
description: Asked for edge cases of a Storybook component, Claude writes them as stories in the existing story file's style, including Danish long-word examples.
tags: [edge-case-states]
max_turns: 4
allowed_tools: [Skill]
---

Can you add the edge-case states to my Storybook file for this notification banner? Here's the story file as it is now:

```tsx
// NotificationBanner.stories.tsx
import type { Meta, StoryObj } from '@storybook/react';
import { NotificationBanner } from './NotificationBanner';

const meta: Meta<typeof NotificationBanner> = {
  component: NotificationBanner,
  args: { title: 'Your order is on its way', message: 'Expected delivery Thursday.', variant: 'info' },
};
export default meta;
type Story = StoryObj<typeof NotificationBanner>;

export const Default: Story = {};
```

The component props are `title: string`, `message?: string`, `variant: 'info' | 'error'`, `loading?: boolean` and `onClose?: () => void`.
