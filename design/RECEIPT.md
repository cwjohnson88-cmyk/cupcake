# Brand delivery — checked in, and what's implemented

Received: `Icon direction and SVG format.zip`, then
`Icon direction and SVG format2.zip` → `design/delivered/` (v2 is what's
there now; v1 is in the git history).
Implemented: commit below. My own verification renders are in
`delivered/_verification/`.

**Verdict: accepted and shipped**, with the light theme warmed and the tagline
set by the owner (see *Owner's changes* below). It is the most complete handoff
we've had — the numbers are in it, the gaps are declared rather than hidden, and
every technical claim I could test was true.

---

## The seven checks I said I'd run

| # | Check | Result |
|---|---|---|
| 1 | Every REQUIRED item present and opens | **Pass**, with three declared gaps (below) |
| 2 | Icon rendered at 48px and 16px and looked at | **Pass** — `_verification/_my-small-size-zoom.png` |
| 3 | Icon under circle / squircle / rounded-square masks | **Pass** — masked independently, nothing clips |
| 4 | Wordmark contrast measured on both papers | **Pass** — 9.90:1 light, 11.39:1 dark |
| 5 | iOS 1024 checked for an alpha channel | **Pass** — true 24-bit RGB, colour type 2. So are all 20 other iOS exports |
| 6 | Every supplied colour measured | **Pass with one correction** (below) |
| 7 | On a real phone beside Soufflé | **Pass** — installed on the A42; unmistakably different at launcher size |

Also verified, because they were claims rather than files:

- **Safe zone.** Design said the furthest artwork corner sits 32.4 units from
  centre against the 33-unit guaranteed circle. Measured from the actual 432px
  foreground: **32.35 units.** True.
- **The small-size hand-tune.** Claimed: rules dropped at and below 29px,
  present from 32px. Verified by magnifying the real exports — 16/20/29px are
  ruleless with an enlarged C, 32/48px carry the rules. True. (My first
  automated check said otherwise; the check was wrong, not the artwork.)
- **Dimensions.** Every one of the 60+ icon exports matches the size in its
  filename. The `.ico` contains all seven sizes.

## The one correction

**`brass` #D9B45C measures 1.76:1 on light paper, not the 2.0:1 stated.**

More importantly, design describes it as *"surfaces and large text only"*. The
large-text half is wrong: 1.76:1 fails even the 3:1 bar for large text and UI
edges. It is a **surface-only** value on the light paper. (On the dark paper it
measures 9.03:1 and is fine for anything.)

This mattered, because **the app was misusing it.** `Brand.gold` resolved to
`brass` and was painting small text in six places — swap notes, bake-day notes,
the unweighed-ingredient warning, deposit reminders, costing hints. Under the
old palette that was 3.79:1 (already under AA). Under the new one it would have
been 1.76:1 — effectively invisible.

Fixed: `Brand.gold` now resolves to `brassText` (#7A5A15, **5.67:1**), and the
two genuine surface uses were repointed to `brass` explicitly.

Design's other figures are off by 0.2–1.8 in seven of twelve cases — rounding,
or measured against a different ground. None of them flips a pass to a fail;
the app's own doc comments now carry my measured values.

## Three gaps design declared, and what I did about them

| Gap | Impact | Resolution |
|---|---|---|
| No `.ai`/`.fig` working file | None | Layered SVG is what my list asked for as an alternative |
| Text is live, not outlined | None **for us** | We rebuild the wordmark in code, so we need the numbers, not outlines — and we have the numbers. The PNGs were rasterised from live Marcellus, so they're correct |
| No PDF vector copies | None | The four generated documents **draw** the wordmark in code; they never place an asset. Nothing to import |

## Two integration bugs I hit — ours, not theirs

1. **The adaptive icon had a 16% inset.** Design's foreground *is* the full
   108dp canvas with the art already fitted to the guaranteed circle. Insetting
   it again shrank the mark to ~29% of the tile instead of the intended 43% and
   made it inconsistent with the legacy icon. Removed.
2. **The adaptive background colour was still `#1B3021`** — Soufflé's green,
   showing around the mark under any mask that reveals it. Now `#253338`.

## One judgement call

The Android launch background was `#000000`, which breaks the palette's own
"never pure black" rule and design didn't specify a splash. Set to the icon's
own ground `#253338` so the splash mark sits on it without a seam. Easy to
change if design would rather it were the paper.

---

## Round two — design's reply, checked

Every icon file came back **byte-identical**, so nothing needed reinstalling.
The change set was exactly the tagline-bearing exports, the docs, and one new
folder. That's a disciplined redelivery, not a re-send.

| They said | Checked |
|---|---|
| Tagline replaced, not supplemented | **True** — all 13 tagline-bearing SVGs read "baked to perfection"; the only surviving "bake to perfection" is a quotation in NOTES.md explaining the change |
| `brass` restated as surface-only, 1.77:1 | **True**, and it matches my measurement to 2dp. They endorse the `Brand.gold` → `brassText` fix |
| Every figure recomputed | **True** — all 15 checkable figures now agree with mine exactly. Their first round was off by 0.2–1.8 in seven places; this round is off by nothing |
| Tagline-floor contradiction resolved | **True** — 28 was the *type size*, not cap height. Hard floor is ~19px of cap height, which is what the code already did |
| Monochrome layer for Android 13+ | **Added and verified** — white on transparent at all five densities, artwork inside the 33-unit guaranteed circle |
| Splash decision endorsed | Noted; `#253338` stays |

**They also tuned four of my warm neutrals** — same warm cast, more contrast.
Adopted, because they're strictly better and it keeps the app and the sheet in
sync:

| Token | Mine | Theirs | Contrast |
|---|---|---|---|
| `ink` | `#1F1D19` | `#1E1B16` | 15.07 → **15.37** |
| `inkSoft` | `#433D33` | `#403A31` | 9.63 → **10.07** |
| `muted` | `#6B6255` | `#655C4E` | 5.37 → **5.89** |
| `faint` | `#A79D8D` | `#9E9584` | surface value |

One thing they raised that we should keep in view: **the slate ground measures
1.22:1 against a dark (#232323) wallpaper**, so at 16px and 32px the tile has
almost no visible edge and only the butter C reads. It passed on the real device
at launcher size, so the artwork is unchanged — but if small dark-wallpaper
contexts ever matter, the fix is to lighten the ground one step, not redraw.

## What still needs an answer

1. ~~**The tagline.**~~ **SETTLED and now matched by design's exports:**
   "baked to perfection", the past participle, parallel with Soufflé's
   "composed to perfection".
2. ~~`brass` described as a large-text colour~~ — **corrected by design in
   round two.** `design/butter-explained.png` remains the plain-language
   version of why.
3. ~~Two documents disagreeing on the tagline floor~~ — **resolved in round
   two.** 28 was the type size, not the cap height; the proof sheet is
   corrected. The ratio table is the authority.
4. ~~Monochrome mark~~ — **delivered in round two and shipped.**
5. **Photography direction** is still not supplied, and design says it is a
   separate piece of work. The only outstanding item.

## Owner's changes after first look

- **Tagline → "baked to perfection"** (see above).
- **The light theme was warmed.** Design's light theme was monochrome slate:
  the metal only ever appeared on surfaces and in dark mode. On instruction,
  the surfaces are warm now (paper `#F6F2EA`, wash `#EDE7DA`, rule `#E0D8C8`,
  and warm-cast neutrals) and **`leaf` — the accent for text and icons — is the
  deep butter `#7A5A15` (5.70:1)** instead of slate. Slate is kept for
  structure: buttons, nav and the icon ground, so the app still matches its
  own icon. Every token still clears its bar; nothing dropped below AA.

## What changed in the app

- All 13 palette tokens swapped, light and dark — values only, no layout moved
- `Brand.gold` repointed off the surface value; two surface uses made explicit
- Wordmark: gap 0.30 → 0.26 of type size; tagline roman, not italic; tagline
  tracking 0.20em → 0.26em; text → "baked to perfection" (owner's form)
- The PDF documents' palette and wordmark took the same three changes
- Icons installed on all four platforms (Android adaptive + legacy, iOS 21
  slots, macOS 7, Windows `.ico`)
- Adaptive-icon inset removed; background colour and launch background fixed
