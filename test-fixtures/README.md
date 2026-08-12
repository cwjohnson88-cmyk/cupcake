# Scan test card

`recipe_card.jpg` is a deliberately awkward recipe card for checking the
"Scan a recipe" flow against a real model call. Every line in it is a trap for
a specific rule in `_extractionRules` (see `app/lib/ai_service.dart`).

Run it: More → AI features must show "AI key — connected", then
Recipes → New recipe → **Scan a recipe** → category **Cookies & bars** →
Choose from gallery → this card.

## What should come back

| On the card | Should land as | Why it's here |
|---|---|---|
| Gran's Chocolate Chip Cookies | the name | plain |
| "Makes 24 cookies" | `yieldCount` 24, `yieldUnit` cookies | the bakery axis |
| Prep 20 / Bake 12 | prep, cook | plain |
| **280 g plain flour** | weight **280 g**, flagged **as flour** | the formula depends on both |
| 225 g unsalted butter | weight 225 g, NOT flour | flour flag must be selective |
| **1 cup light brown sugar** | **no weight at all** | a cup is not a weight — it must not guess |
| **8 oz dark chocolate** | **≈227 g** | stated imperial converts (1 oz = 28.35 g) |
| 2 large eggs, 1 tsp vanilla | no weights | nothing to convert |
| "Bake at 180°C / 350°F" | stays inside that method step | temperatures are not a field |
| **"From Gran's recipe tin, 1968…don't overbake"** | the **notes**, under "From the card:" | the `leftover` promise — nothing is discarded |
| — | category **Cookies & bars** | the user's pick, not the model's guess |

If the flour weight and flag both arrive, the recipe should open with the
baker's formula already working: 280 g flour = 100%, butter ≈ 80%.

## Known gap

This has never been run against a live model call. The parser contract is
covered by `app/test/scan_parse_test.dart`, and the flow was walked on the A42
as far as the gallery picker, but the phone dropped off USB before the result
could be captured. First person with a working cable should finish it.
