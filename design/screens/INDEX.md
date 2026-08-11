# Screens

Start with `00-contact-sheet.png` — everything at a glance.

Screens **01–11** are photographs of a real device (Samsung A42, 720×1600,
xhdpi) running the release build, so they show real rendering at real density,
Android status bar and all.

Screens **12–14** are rendered from the app's own test harness with sample
data, because they need a populated price book, a multi-recipe bake day and a
set of menus that the demo phone doesn't have. Same code, same fonts, same
colours — just wider (390dp) and without the device chrome.

| File | What it shows | Why it matters to you |
|---|---|---|
| `01-home.png` | Home | **The wordmark in situ.** This is the mark's main home. |
| `02-recipes-list.png` | The cookbook | Empty-ish; shows list typography |
| `03-recipe-with-formula.png` | A recipe with its baker's formula | The densest data on any screen — numbers matter here |
| `04-recipe-scaled-25-batches.png` | The same recipe scaled to 50 loaves | Large figures with thousands separators |
| `05-editor-yield-fields.png` | The recipe editor, yield section | Form density on a 360dp phone |
| `06-editor-weights-and-flour-flag.png` | Ingredient rows with weights | The tightest row in the app: name, weight, two icon buttons |
| `07-substitution-library.png` | The swap library | Long-form guidance text |
| `08-bake-days-list.png` | Bake days | List with derived subtitles |
| `09-bake-day-plan.png` | A bake day worked backwards | The app's signature screen — and the warning state |
| `10-more-menu.png` | The More tab | Icon-led navigation; note the icon style in use |
| `11-how-many-do-you-need.png` | The backwards-planning dialog | Dialog + keyboard treatment |
| `12-costing-three-ways.png` | Cost per batch / unit / serving | Numbers as display type |
| `13-variant-review.png` | Reviewing suggested substitutions | Strikethrough / replacement pattern, warning colour in use |
| `14-menus-filtered.png` | Menus filtered by type, region, holiday | Filter chips |

## What to look at, if you're short on time

1. `01` — where the wordmark actually lives.
2. `09` — the app at its most characteristic.
3. `03` — the typographic problem: a table of weights and percentages that has
   to stay readable on a phone in a bakery.
