---
description: Asked for the edge cases of an HTML sketch, Claude produces the states as HTML, including Danish long-word examples.
tags: [edge-case-states]
max_turns: 4
allowed_tools: [Skill]
---

Jeg sidder med en HTML-skitse af en ordrelinje i kurven. Kan du vise mig edge cases for den, så jeg kan se hvordan den opfører sig? Her er skitsen:

```html
<div class="order-line" style="display:flex; gap:12px; align-items:center; width:360px; font-family:sans-serif">
  <img src="lamp.jpg" width="64" height="64" alt="Bordlampe i messing">
  <div style="flex:1">
    <div style="font-weight:bold">Bordlampe</div>
    <div style="color:#555">Messing · 1 stk.</div>
  </div>
  <div style="font-weight:bold">899 kr.</div>
</div>
```
