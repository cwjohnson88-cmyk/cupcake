# Cupcake — brand package for design

**The ask:** a **wordmark** and an **app icon** for Cupcake, a baking app for home
bakers and small bakeries.

Everything you need to understand the product is in this folder. Everything we
need back from you is in `DELIVERABLES.md` — please read that one **before you
start**, not after. It is specific about file formats and sizes because the
last handoff on our sibling app arrived as a written description with no
artwork at all, and the app shipped for months with the wrong icon as a result.

---

## What's in the box

| | |
|---|---|
| `BRIEF.md` | The product, who uses it, the current theme, and the two things we're asking for. **Start here.** |
| `DELIVERABLES.md` | Exactly what has to come back, in what format and what size. This is the acceptance checklist. |
| `screens/` | 14 screenshots of the app as it stands today. |
| `palette/` | The current palette, light and dark, with measured contrast. |
| `tokens.json` | The same palette, machine-readable. |
| `current-marks/` | What's in the app right now — including the icon that has to go. |

## The state of play, honestly

Cupcake was forked from a sibling app (**Soufflé**, a catering app) and the
brand was never redone. So:

- **The app icon is literally Soufflé's** — a green ground, gold cutlery, and
  an **S** on the plate. Wrong app, wrong letter, wrong palette. See
  `current-marks/current-android-launcher-192.png`. This is the most urgent
  item.
- **The wordmark is real but provisional.** It is letterspaced Marcellus
  capitals between two hairline rules — drawn in code, not placed as an image.
  See `current-marks/current-wordmark-in-app.png`. It is decent and you are
  free to keep its bones, improve it, or replace it.
- **The palette is provisional** — cocoa, raspberry, cream. It was chosen to be
  swappable: every value is a named token, so you can change the colours
  without anyone touching layout code. If the identity you design wants
  different colours, say so and give us the values.
- **The tagline is a placeholder.** "baked to order" was written by us as
  filler. Nobody is attached to it.

## Ground rules

1. **Send files, not descriptions.** A mark described in prose cannot be built.
2. **Send the working file**, not only exports. When something needs a 2px
   adjustment we have to fix it at the source; we cannot recover a layer's
   transform from a flattened PNG.
3. **If you change the type, send the licensed font files** and confirm they
   may be embedded in a shipped application.
4. Ask us anything. Half-answered questions cost more than a phone call.
