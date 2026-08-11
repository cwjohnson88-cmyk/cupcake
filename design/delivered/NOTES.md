# Cupcake — notes, decisions, and the answers you asked for

Mark: the letter **C** in Marcellus, optically centred between two hairline
rules. Palette: **Slate & butter**. Everything in this package is sRGB.

---

## 1. DELIVERABLES §5 — code or artwork?

**(a) Keep it code-reproducible.** Both the wordmark and the mark.

The mark is a Marcellus glyph between two rects. There is nothing in it that a
raster does better, and your existing `Brand.wordmark()` already proves the
approach holds up. The exports in this package exist for the four generated
documents and for the platform icon slots, which have to be files. They are not
the source of truth. If a number below and a PNG here ever disagree, the number
wins.

### Wordmark — the numbers

| | |
|---|---|
| Typeface | Marcellus Regular, capitals |
| Cap height | 0.70 × font size (flat-letter cap; round letters such as C and U overshoot it slightly) |
| Tracking | 0.26em, tightening to 0.20em below 24px |
| Rule weight | 1.6% of cap height, floored at one whole logical pixel |
| Rule width | tracked width of the word **minus the trailing track** |
| Gap, nominal | 0.26 × type size (was 0.30) |
| Gap, measured rule-to-cap | 0.674 × cap height — use this one if you are positioning optically |
| Tagline face | Spectral **Regular** (was italic) |
| Tagline size | 0.40 × type size |
| Tagline tracking | 0.26em, same as the word |
| Tagline baseline | 0.89 × cap height below the lower rule |
| Tagline dropped below | hard floor 11px of tagline type size = 27.5px of type size = **~19px of cap height**. Recommended floor 24px of cap height |
| Font scale | the mark ignores the user's font-size setting |

Three things changed from what ships today, and only three:

1. The rules stop at the word's optical width instead of overhanging by a full
   trailing track. They now read as a frame rather than a table row.
2. The gap tightened 0.30 → 0.26 of type size, which pulls the three elements
   into one object instead of three stacked ones.
3. The tagline lost its italic. Spectral roman at the word's own tracking stops
   it looking like a caption apologising for the logo.

### Mark — the numbers

On a 108-unit square, which is also the Android adaptive canvas:

| | |
|---|---|
| Ground | `#253338` |
| Rules | `x=31, width=46, height=1.8`, at `y=31.2` and `y=75.0` |
| Letter | `C`, Marcellus Regular, `font-size=40`, `text-anchor=middle` at `x=53.2`, baseline `y=68` |

`x=53.2` rather than `54` is deliberate: Marcellus's C has asymmetric side
bearings, so centring the glyph's advance width leaves it visibly right of
centre. 0.8 units left corrects it.

**Dark-wallpaper edge.** The slate ground measures 1.22:1 against a #232323
wallpaper, so at 16px and 32px the tile has effectively no visible edge and only
the butter C reads. Fine at 48px, where the mask shape supplies the edge. It
passed on a real device at launcher size, so we have not changed the artwork —
but if small dark-wallpaper contexts matter, lighten the ground one step rather
than redraw the mark. Noted on the actual-size proof.

**Small-size behaviour.** At and below 29px the rules are dropped and the C is
scaled to 62% of the canvas height. This is a hand-tune, not a downsample — at
16px a 1.67%-of-canvas rule resolves to one grey row and reads as dirt. Every
export at or below 29px in this package uses the ruleless variant; 32px and up
carry the rules at a 1px floor. If you regenerate icons yourself, keep that
threshold.

---

## 2. BRIEF §7 — the five questions

### 1. The cupcake problem

The mark does not depict food. It is the name's initial in the wordmark's own
typeface, between the wordmark's own rules — so it describes the *app*, not a
product category. A sourdough baker sees a C between two rules; nothing in it
claims the app is about cake. The name still says Cupcake, and that is a name,
which is allowed to be a name. The identity's job was to stop the mark from
narrowing it further, and a letterform does that without pretending the name
isn't what it is.

The alternative we drew and rejected was a fluted case with a risen dome over
it. It was warmer and it survived 16px better. It also put a cupcake on the home
screen of a wholesale bread business, which is the exact failure the brief
named.

### 2. Tagline

**baked to perfection**, the owner's form, is the tagline in every export here.
The past participle is deliberate and it is the form that ships — it reads as
parallel with Soufflé's "composed to perfection". An earlier round of exports
said "bake to perfection"; those have been replaced, not supplemented.

For the record, the three I had proposed were *flour first*, *by weight, by
hand* and *every batch, counted*; they are noted only so a later reader knows
the phrase was chosen rather than defaulted to.

The hard floor is 11px of tagline type size. Since the tagline is 0.40 × type
size and the cap is 0.70 × type size, that is 27.5px of type size and **~19px of
cap height**. Below that the tagline must be dropped rather than set smaller.
The floor we recommend in practice is 24px of cap height, and the tagline is
always dropped in the icon lockup. The lockups without it are supplied for
exactly that.

A previous version of the clear-space proof gave this floor as 28px of cap
height. That was wrong — 28 was the *type size*, not the cap height. The proof
sheet has been corrected. Where any two of our documents disagree, the ratio
table above is the one to trust.

### 3. Wordmark: code or artwork?

Code. See §1 above.

### 4. Sibling relationship

**Family resemblance, per your answer.** Shared construction logic — a single
centred element on a flat dark ground, no illustration, no bevel — and a shared
sense of weight. Different subject and a palette that does not overlap: Soufflé
is green with gold, Cupcake is slate with butter. The two are neighbours in
manner and clearly separable at 48px, which is the only test that matters. The
proof sheet shows them side by side.

Worth flagging: we also drew this palette in olive, and olive sat too close to
Soufflé's green to be safe at 48px. That is why the ground is slate.

### 5. Palette

**Changed.** Cocoa/raspberry/cream is replaced by Slate & butter. Every role in
`tokens.json` keeps its name and its job, so this is a values-only swap in
`app/lib/brand.dart` — no layout code moves.

Values, mapping and measured contrast: `colour/tokens.json` and
`colour/token-mapping.csv`. Everything used for body text clears 4.5:1.
`faint` is still deliberately below AA and still must not carry anything
readable.

**Correction to the first delivery — `brass` #D9B45C.** We stated 2.0:1 on
light paper and described it as "surfaces and large text only". Both halves were
wrong. It measures **1.77:1**, which fails even the 3:1 large-text and UI bar,
so on light paper it is a **surface and fill value only** and must never carry
text or a UI edge there. On dark paper it is 9.03:1 and fine for anything. Your
repointing of `Brand.gold` to `brassText` (#7A5A15, 5.70:1) is the right fix
and the sheet now says so.

Every figure in `tokens.json` and `token-mapping.csv` has been recomputed
against the shipped values with the WCAG 2.1 relative-luminance formula, no
rounding up. Several of our first-delivery figures were off by 0.2–1.8. The new
ones agree with your measurements.

**Light theme warmed.** On the owner's instruction the light surfaces are warm
(paper `#F6F2EA`, wash `#EDE7DA`, rule `#E0D8C8`, warm-cast neutrals) and
`leaf` — the accent for text and icons — is deep butter `#7A5A15` (5.70:1)
rather than slate. Slate stays as structure: buttons, nav and the icon ground,
so the app still matches its own icon. Every token clears its bar; nothing fell
below AA. This is the shipped state and `tokens.json` reflects it.

No health, medical or nutritional claim appears anywhere in this package.

---

## 3. Three gaps you should know about before you open the folder

I would rather say these plainly than have you find them.

**No `.ai`, `.fig` or `.sketch` working file.** The working files here are
layered SVG (`source/`), which your list accepts. Layers are named in plain
English and the safe-zone guide is on its own layer at zero opacity.

**Text is live, not outlined.** I could not produce an outlined copy — outlining
requires font tooling I do not have. Both faces are Marcellus and Spectral,
already embedded in the app under SIL OFL, so nothing needs licensing. To get
your outlined copy: open `source/cupcake-wordmark-layered-live-text.svg` in
Figma, select the text, Outline Stroke / flatten, save alongside. It is one
step, and you said you would be rebuilding in Figma anyway. The PNG exports are
already resolution-independent of this problem — they were rasterised from live
Marcellus at high resolution, so the letterforms in them are correct.

**No PDF vector copies.** `wordmark/svg/` is the vector source. Noted from your
receipt that this is moot — the four generated documents draw the wordmark in
code and never place an asset.

One small mechanical note: `@` is not a legal filename character in the system
that produced these, so `wordmark-horizontal-tagline-slate@2x.png` is written
`wordmark-horizontal-tagline-slate-2x.png`. Rename on receipt if your build
expects the `@`.

---

## 4. What changed in the mark for mask safety

The rules started at 54 units wide, matching the wordmark's proportions. At that
width the rule ends sat 36.7 units from centre, outside the 66dp guaranteed
circle, and clipped under a circle mask. They are now 46 units wide and inset to
`x=31`, which puts the furthest corner at 32.4 of 33 units.

This is the one place the icon deliberately diverges from the wordmark's
proportions. If you rebuild the icon from the wordmark's numbers you will
reintroduce the clip.

---

## 5. Where things are

```
cupcake-brand/
  source/    layered SVG working files, live text
  wordmark/  svg/ (20 files: 5 lockups × 4 colourways)
             png/ (72 files: 6 lockups × 4 colourways × 3 scales)
  icon/
    master/  icon-master.svg · icon-master-1024-no-alpha.png
    android/ foreground/ (5 densities + svg) · background/ (5 + svg + hex)
             legacy/ (48 72 96 144 192) · monochrome/ (5 + svg, themed icons)
    ios/     1024 no-alpha + 20 hand-tuned sizes, all encoded without alpha
    macos/   16 32 64 128 256 512 1024
    windows/ app_icon.ico (16 24 32 48 64 128 256) + the individual PNGs
  proofs/    mask safety · actual size beside Soufflé · clear space
             (only the actual-size row is 1:1; the mask row is the 432px
             foreground at 180px, and Soufflé's tile is a browser downscale
             of its 192px launcher — stated on the sheet itself)
  colour/    tokens.json · token-mapping.csv
  NOTES.md   this file
```

Android background layer is a solid colour: **`#253338`**. PNGs are supplied at
all five densities anyway, in case your build prefers a layer to a hex.

**The adaptive foreground is the full 108dp canvas, already fitted.** Do not
apply a further inset — the artwork is sized to the 66dp guaranteed circle as
supplied. Insetting again shrinks the mark to about 29% of the tile instead of
43% and desyncs it from the legacy icon.

**Monochrome layer added** at `icon/android/monochrome/` for Android 13+ themed
icons: the same artwork as solid white on transparent, for the system to tint.
No ground — the system supplies it.

**Splash.** Setting the launch background to the icon's own ground `#253338` is
right; it is a palette value, and the mark sits on it without a seam. Pure black
would break the palette's own rule. Photography direction is still not supplied
and is a separate piece of work if you want it.

The iOS 1024 and the 1024 master are encoded as true 24-bit PNG — colour type 2,
no alpha channel at all, not merely opaque. Check them; they will pass.

No asset in this package fetches anything at runtime.
