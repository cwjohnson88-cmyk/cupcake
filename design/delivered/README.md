# cupcake-brand

Wordmark and app icon for Cupcake. Mark: the letter **C** in Marcellus between
two hairline rules. Palette: **Slate & butter** — `#253338` ground, `#E8CC86`
mark, replacing the provisional cocoa/raspberry values.

**Read `NOTES.md` first.** It carries the DELIVERABLES §5 decision (code, not
artwork), the answers to BRIEF §7, the exact construction numbers, and three
gaps in this package that you should know about before you open the folders.

```
source/    layered SVG working files, live text, layers named in English
wordmark/
  svg/     5 lockups × 4 colourways
  png/     6 lockups × 4 colourways × 3 scales, transparent, 1000px base at 1x
icon/
  master/  icon-master.svg · icon-master-1024-no-alpha.png
  android/ foreground/ background/ legacy/
  ios/     1024 + 20 hand-tuned sizes, all true 24-bit PNG, no alpha channel
  macos/   16 32 64 128 256 512 1024
  windows/ app_icon.ico (16 24 32 48 64 128 256) + individual PNGs
proofs/    mask safety · actual size beside Soufflé · clear space and rules
colour/    tokens.json · token-mapping.csv
NOTES.md
```

Android adaptive background is a solid colour: **`#253338`**. PNGs are supplied
at all five densities as well, in case your build prefers a layer.

Colourways are named `slate` (light theme), `butter` (dark theme), `black`
(run sheets), `white` (reversed on a slate fill).

Scales are written `-1x` / `-2x` / `-3x` rather than `@1x` — `@` is not a legal
filename character in the system that produced them. Rename on receipt if your
build expects the `@`.

Nothing here fetches anything at runtime. Everything is sRGB.
