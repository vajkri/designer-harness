# The harness is project-agnostic

The harness holds only how Claude works with a designer. Design-system facts (tokens, components, Storybook URLs) live in each repo's own project rules, and the house rules tell Claude to read them. Putting Accelerator knowledge in the harness would be easier at first, but it would go stale whenever the design system changes and mislead Claude in customer repos.
