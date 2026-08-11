# What has to come back

This is the acceptance checklist. Please read it before starting, and tick it
before sending. Anything marked **REQUIRED** blocks implementation — we
physically cannot ship without it.

Why it is this specific: the previous handoff on our sibling app arrived as a
written description of a mark with **no artwork whatsoever** — no SVG, no PNG,
no working file. The app shipped with a placeholder icon for months. We would
rather over-specify than repeat it.

---

## 1. Source / working files — **REQUIRED**

- [ ] The **editable working file** for every mark: `.ai`, `.fig`, `.sketch` or
      layered `.svg`. Not a flattened export, not a screenshot, not a link to a
      viewer.
- [ ] Text kept **live** in one copy and **outlined** in a second copy. We need
      live text to adjust tracking and outlines to guarantee rendering.
- [ ] Layers named in plain English.
- [ ] **sRGB throughout.** No CMYK, no embedded exotic profiles.

> If a link to a shared design tool is all that exists, export the files and
> send them too. We build offline; we cannot depend on a hosted document.

## 2. Wordmark exports — **REQUIRED**

For **each** of these lockups:

- horizontal, with tagline
- horizontal, without tagline
- stacked, with tagline
- stacked, without tagline
- mark-only (if your design has a separable mark)

…in **each** of these colourways:

| Colourway | Use |
|---|---|
| Raspberry on cream | light theme, default |
| Blush on near-black | dark theme |
| Single-colour **black** | black-and-white printing (run sheets) |
| Single-colour **white / reversed** | on a cocoa fill |

…deliver:

- [ ] **SVG**, text outlined, no clipping mask larger than the artwork, viewBox
      tight to the mark
- [ ] **PNG** on a transparent background at **@1x, @2x, @3x** — base width
      1000px for @1x
- [ ] **PDF** vector copy (for the documents the app generates)

Naming: `wordmark-{lockup}-{colourway}@{scale}.png`, e.g.
`wordmark-horizontal-tagline-raspberry@2x.png`.

## 3. Wordmark rules — **REQUIRED**

- [ ] **Clear space**, expressed as a ratio of cap height (e.g. "1× cap height
      on all sides"), with a diagram.
- [ ] **Minimum size** in px for screen and mm for print, for each lockup.
- [ ] **Tracking** in em, and the **rule weight** as a percentage of cap height
      if your design keeps the rules.
- [ ] What is **not** allowed: stretching, re-colouring, adding effects,
      rebuilding in another typeface — whatever matters to you, stated.

## 4. App icon — **REQUIRED**

### Masters
- [ ] **SVG master**, artboard square, no bleed
- [ ] **1024×1024 PNG**, **no alpha channel** (flattened onto its ground —
      this is an Apple requirement and a submission will be rejected without it)

### Android adaptive icon
The canvas is 108dp; only the **middle 66dp is guaranteed visible**. Corners are
cropped by whatever mask the launcher uses, and the layers are scaled during
animation.

- [ ] **Foreground layer**, transparent PNG, at all five densities:
      `108×108, 162×162, 216×216, 324×324, 432×432`
- [ ] **Background layer** — either a solid colour (give us the hex) or PNGs at
      the same five sizes
- [ ] **Legacy square icon** (pre-Android 8) at `48, 72, 96, 144, 192`
- [ ] A **mask-safety proof**: your icon shown under circle, squircle and
      rounded-square masks. If it fails one, we'd rather know from you.

### iOS
- [ ] `1024×1024` (no alpha) — **REQUIRED**
- [ ] Hand-tuned exports at `20, 29, 40, 50, 57, 60, 72, 76, 83.5` in `@1x/@2x/@3x`
      as applicable, **or** written permission for us to downsample from the
      1024 master. Below 40px, automatic downsampling of fine detail usually
      falls apart — if your mark has hairlines, we need your hand-tuned
      versions.

### macOS
- [ ] `16, 32, 64, 128, 256, 512, 1024` PNG

### Windows
- [ ] A single **`.ico`** containing `16, 24, 32, 48, 64, 128, 256`
      *(or the individual PNGs and we'll assemble it — say which)*

### Icon proof
- [ ] A proof sheet showing the icon at **48px and 16px actual size**, on a
      light and a dark wallpaper, **beside the Soufflé icon** (in
      `current-marks/`) so we can both see they're distinguishable.

## 5. One decision we need in writing — **REQUIRED**

The wordmark is currently **drawn in code** (tracked capitals, measured rules —
see `BRIEF.md §4`). That's why it stays crisp at every size and ignores the
user's font-scale setting. Tell us which of these you intend:

- **(a) Keep it code-reproducible.** Then we need the exact numbers: typeface,
  tracking in em, cap-height ratio, rule weight as a % of cap height, gap, and
  the small-size behaviour. We rebuild it and it stays resolution-independent.
- **(b) It becomes placed artwork.** Then §2's exports are the real asset, and
  we need you to confirm the minimum sizes hold, because a raster wordmark on a
  cream ground at 11px is a different problem from a drawn one.

Either is fine. Silence is not — it's how we end up with neither.

## 6. Colour — **REQUIRED**

- [ ] Every colour in the identity as **hex**, mapped to the token it replaces
      (`paper`, `wash`, `ink`, `inkSoft`, `muted`, `faint`, `rule`, `leafFill`,
      `leaf`, `wordGold`, `brass`, `brassText`, `chili`) — see `tokens.json`.
- [ ] **Both** light and dark values for every token.
- [ ] If you're keeping our palette, say so explicitly; "no change" is an
      answer we can act on.

## 7. Type — **REQUIRED IF CHANGED**

If the identity uses a face other than Marcellus / Spectral:

- [ ] The **licensed font files** (`.ttf` or `.otf`)
- [ ] The **licence**, and written confirmation it permits **embedding in a
      distributed application** on Android, iOS, macOS and Windows
- [ ] Which weights and styles are actually used
- [ ] A fallback for the weights you don't supply

We cannot ship a font we can't license, and we won't substitute a lookalike
without telling you.

## 8. Nice to have — not blocking

- [ ] Splash-screen treatment (the app currently shows the wordmark on paper)
- [ ] A monochrome/notification version of the mark (Android themed icons)
- [ ] Any photography art direction, if the identity implies one
- [ ] A one-page rationale — genuinely useful when we're deciding whether a
      later change breaks the idea

---

## How to send it

One `.zip`, folder structure mirroring this document:

```
cupcake-brand/
  source/            working files
  wordmark/          svg/ png/ pdf/
  icon/
    master/          svg + 1024 no-alpha
    android/         foreground/ background/ legacy/
    ios/  macos/  windows/
  proofs/            mask safety, size proofs, wallpaper proofs
  colour/            hex values + token mapping
  fonts/             only if the type changed
  NOTES.md           the §5 decision + answers to BRIEF §7
```

## What we do on receipt

So there are no surprises, this is exactly what gets checked:

1. Every **REQUIRED** box above is present and opens.
2. The icon is rendered at 48px and 16px and looked at — not inspected in a
   viewer at 400%.
3. The icon is put under the three Android masks.
4. Wordmark contrast is **measured** on both papers: 4.5:1 for small text,
   3:1 for large.
5. The 1024 iOS master is checked for an **alpha channel** (a common rejection).
6. Every supplied colour is measured against its background.
7. It goes on a real phone next to Soufflé before anyone calls it done.

Anything that fails comes back with the measurement attached, not an opinion.
