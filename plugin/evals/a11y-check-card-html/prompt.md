---
description: Asked to check a component for accessibility, Claude runs the accessibility check and reports severity-ordered problems, each with a fix, in plain language.
tags: [accessibility-check]
max_turns: 4
allowed_tools: [Skill]
---

Can you check this product card for accessibility before I hand it to the developers? It's an HTML sketch, here's all of it:

```html
<div style="background:#ffffff; padding:16px; width:280px; font-family:sans-serif">
  <img src="sofa.jpg" width="248" height="160">
  <h3 style="color:#222; font-size:18px">Nordic 3-seater sofa</h3>
  <p style="color:#aaaaaa; font-size:14px">Wool blend, light grey</p>
  <p style="color:#222; font-size:16px; font-weight:bold">DKK 7.999</p>
  <div style="display:flex; justify-content:space-between; align-items:center">
    <div onclick="addToBasket()" style="background:#1a73e8; color:#fff; padding:10px 16px; border-radius:4px">Add to basket</div>
    <button onclick="toggleFav()" style="width:20px; height:20px; padding:0; border:none; background:none">
      <img src="heart.svg" width="20" height="20">
    </button>
  </div>
</div>
```
