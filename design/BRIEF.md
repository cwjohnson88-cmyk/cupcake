# Cupcake — design brief

## 1. What the product is

Cupcake is an **offline-first baking app** that runs on Android, Windows and
(scaffolded) iOS/macOS. It serves two people at once:

- **The home baker** who wants their recipes kept properly, scaled without
  arithmetic, and adapted for the friend who can't eat gluten.
- **The small bakery or cottage-food business** who needs to know what a batch
  costs, how many batches a 300-cookie order is, and what time they have to get
  up to have it all out by seven.

It is not a social app, not a feed, not a subscription funnel. It is a tool
that gets used with flour on your hands.

### What it actually does

Four things, and they're worth understanding because the mark has to sit on top
of them:

1. **The baker's formula.** Ingredients carry weights, flours are flagged, and
   the app shows every ingredient as a percentage of the flour — the way a
   bakery writes a recipe. Hydration, total dough weight, the lot.
   *(see `screens/03-recipe-with-formula.png`)*
2. **Scaling that respects reality.** "I need 50 loaves" becomes 25 batches,
   because you can't mix 1.4 of a dough. *(`screens/04`, `screens/11`)*
3. **Substitutions and variants.** A library of swaps — gluten-free,
   dairy-free, vegan — that the app *suggests* and the baker approves, saving
   the result as a named variant of the recipe. It never rewrites a recipe on
   its own. *(`screens/07`, `screens/13`)*
4. **Bake days.** You say what you need and when it must be ready; the app works
   backwards through batches, mixes, oven loads and cost to tell you what time
   to start — and tells you when the day won't fit in a day.
   *(`screens/09`)*

## 2. Who is holding the phone

A baker at 5am, one-handed, in a warm room, possibly with a phone in a plastic
bag. Often standing, often in a hurry, sometimes with reading glasses off.

That has consequences you can design for:

- **Legibility beats cleverness.** Every screen is read at arm's length.
- **The app is calm on purpose.** No badges, no streaks, no confetti.
- **It admits what it doesn't know.** When a recipe hasn't said how long it
  bakes, the app says the schedule is a guess rather than inventing one. The
  identity should feel like something that tells you the truth.

## 3. Tone

Warm, plain-spoken, a little old-fashioned in the typography and completely
modern in what it does. Think a well-set cookbook rather than a startup.

Adjectives we'd accept: **warm, careful, unfussy, honest, appetising.**
Adjectives we'd reject: playful, quirky, techy, "fun", childish, cute.

⚠️ **The name says Cupcake; the product is all of baking.** It covers bread,
laminated pastry, pies, wholesale production. A mark that is literally a
cupcake and nothing else would misdescribe the app to a sourdough baker. We
are not forbidding a cupcake — we are saying the mark has to leave room for
someone whose whole business is loaves. This is the single most interesting
constraint in the brief and we'd like your thinking on it.

## 4. The current theme

### Palette

Full swatches with measured contrast: `palette/palette-light.png` and
`palette/palette-dark.png`. Machine-readable: `tokens.json`.

The short version — **cocoa, raspberry, cream**:

| Role | Light | Dark |
|---|---|---|
| Paper (background) | `#FDF6F0` | `#1E1512` |
| Wash (panels, cards) | `#F7EBE4` | `#2A1E1A` |
| Ink (body text) | `#241B18` | `#F2E7E0` |
| Cocoa (buttons, nav, icon ground) | `#4A2C22` | `#4A2C22` (same) |
| Raspberry (the wordmark) | `#9C3D5A` | `#E8A0B4` |
| Raspberry light (surfaces) | `#C25E7A` | `#C25E7A` |
| Warning / destructive | `#A83A2B` | `#E0876B` |

Notes that matter:

- **Never pure white or pure black.** Paper is warm cream; the dark theme is a
  warm near-black, not grey.
- **Cocoa `#4A2C22` is a FILL, not a text colour in dark mode** — it's the same
  value in both themes, so it disappears on the dark paper. The dark-theme
  accent is the blush `#E8A0B4`.
- **Raspberry light `#C25E7A` measures 3.79:1 on paper** — surfaces and large
  text only. `#8E3550` is the small-text value.
- Every one of these is a named token in `app/lib/brand.dart`. **You can change
  any of them without us touching layout code** — so if the identity wants a
  different palette, propose it with values and we'll swap it.

### Typography

- **Display: Marcellus** (regular only). Screen titles, the wordmark, numbers
  we want to feel considered.
- **Text: Spectral** (regular / italic / medium / semibold). Everything else.
- Both are **SIL OFL** and are already embedded in the app.

If your identity needs a different display face, that's a conversation we're
open to — but see the deliverables list, because we'd need the licensed files
and confirmation they can ship inside an application.

### How the wordmark works today

It is **drawn in code**, not placed as an image (`Brand.wordmark()` in
`app/lib/brand.dart`):

- `CUPCAKE` in Marcellus capitals
- tracking **0.26em**, tightening to 0.20em below 24px
- a **hairline rule above and below**, spanning the tracked width of the word
  minus the trailing track, so the word sits optically centred
- rule weight = **1.6% of cap height**, floored at one whole logical pixel so it
  can never round to a half pixel and go grey on Android
- gap between rule and word = **0.30 × the type size**
- the tagline sits below at 0.40 × the type size, and is **dropped entirely**
  below 11px rather than set smaller
- the mark ignores the user's font-size setting — it's a logo, not text

This matters for your handoff: see the question about code-reproducible vs
placed artwork in `DELIVERABLES.md §5`.

## 5. What we're asking for

### A. The wordmark

The word **Cupcake**, in a form that works:

- at the top of the home screen (currently ~46px cap height on a phone)
- as a small header inside four printed documents the app generates
- on a **light cream** paper and on a **warm near-black** paper
- in **one colour** (we print run sheets in black and white)
- with and **without** the tagline
- as a **horizontal** lockup and a **stacked** one

You may keep the current construction (tracked capitals between rules),
refine it, or replace it. If you replace it, tell us why — we like it, but
we're not married to it.

### B. The app icon

This is the urgent one. The app currently ships **the sibling app's icon**,
letter and all.

It must work:

- at **48×48 px** on an Android home screen — this is the real test
- under Android's **adaptive icon masks**: circle, squircle, rounded square,
  and the "squircle-ish" shapes OEMs invent. The mark lives on a 108dp canvas
  of which only the **middle 66dp is guaranteed visible**; corners get cropped
  and the whole thing can be scaled up during animation.
- as a **Windows taskbar icon at 16px**
- on both a light and a dark home-screen wallpaper
- next to Soufflé, its sibling app, without the two being confused — they'll
  often be installed on the same phone. Related is good; identical is not.

The cocoa `#4A2C22` is the current icon ground and is a sensible default, but
it isn't a requirement.

## 6. Constraints and things not to break

- **Offline-first.** No asset may require a network fetch at runtime.
- **The palette is structured as tokens**; keep the roles (paper / wash / ink /
  fill / accent / warning) even if you change the values, so the swap is a
  values-only change.
- **Accessibility:** any colour used for body text must clear **4.5:1** against
  its background; large text and UI surfaces must clear **3:1**. We measure on
  receipt and will send anything that fails back — that isn't a criticism, it's
  just cheaper than shipping it.
- **No health, medical or nutritional claims** anywhere in brand copy.

## 7. Open questions — please answer these in writing

1. **The cupcake problem** (§3): how should the mark handle a name that names
   one product when the app serves all of baking?
2. **Tagline:** "baked to order" is our placeholder. Propose two or three, or
   tell us the mark is better without one.
3. **Wordmark: code or artwork?** See `DELIVERABLES.md §5`. We need a decision,
   not a preference.
4. **Sibling relationship:** how closely should Cupcake and Soufflé resemble
   each other? A shared system, a family resemblance, or unrelated?
5. **Palette:** does the identity you're proposing work in the cocoa/raspberry
   palette, or do you want to change it? If you change it, we need every token
   in §4 replaced.
