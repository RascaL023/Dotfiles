# Depth-clock mask decisions

Why the cutout pipeline looks the way it does, and how to fix what the engine
still gets wrong. Read `README.md` first for the three layers; this file only
covers the mask behind `~/.cache/eww-depth-clock/foreground.png`.

The clock is drawn *under* the cutout, so a mask that keeps background does not
look wrong — it hides digits behind pixels that belong to the wallpaper.
Precision here means **what the mask claims**, not how the composite looks.

## Decisions

| Decision | Why |
|---|---|
| `rembg` is the default engine | works on busy or graded backdrops; `key` only fits flat paper art (`Nyx Bright.png`) |
| `u2netp` is the default model | ~20 s and ~440 MB per build; the 1024 models cost minutes |
| `isnet-anime` stays opt-in (`--model`) | ~210 s / ~1.1 GB for slightly better hair; worth it only where strands matter |
| two-pass crop around the subject | the model resamples to 320x320, so a crop hands it more pixels per strand (table below) |
| flags `-a -af 250 -ab 5 -ae 6 -om` | `-a` keeps strand tips soft; `-om` returns just the mask |
| clean-up `level 40/75`, `Close Disk:2`, `Erode Disk:1`, `blur 0x0.8` | drops the model's haze and interior slivers, trims the 1px fringe, feathers the edge |
| inference runs under `MemoryMax` scope | this box has no swap; an uncapped model takes the session down |
| `final.png` is hand-owned | the engine result is always a starting point, never the deliverable |

Rejected flags: `-dc` only removes colour on soft edges (the haze is alpha, not
colour); `-ppm` costs 23.6 s for something `Close Disk:2` does in milliseconds;
`-vm` adds a second 1024 model, which does not fit in the budget.

## What it costs

Measured on a 1366x768 output with a 7680x4320 source (`Katana Girl.jpg`), peak
RSS via a `VmHWM` poller:

| Run | Time (then / now) | Peak RSS |
|---|---|---|
| `u2netp -om` | 7 s / 19 s | 445 MB |
| `u2netp -a -af 250 -ab 5 -ae 6 -om` | 9 s / 20 s | 805 MB |
| `u2net` (same 320 canvas, 176 MB checkpoint) | 129 s | 888 MB |
| `isnet-anime` (1024 canvas) | 208 s | 1.05 GB |
| `bria-rmbg` / `birefnet-*` | 382 s | 4238 MB, **OOM-killed** |

The ImageMagick resize of the 8K source adds ~12 s to every build, which is a
large part of what a `generate` feels like. Read the times as relative costs,
not constants.

Only inputs up to ~1.1 GB are safe here; the whole BiRefNet/BRIA family is out
regardless of quality. `DEPTH_REMBG_WIDTH` caps the frame at 2048 — extra pixels
are discarded by the model anyway.

### Two-pass crop

`u2netp` resamples whatever it gets to 320x320, so the subject's share of the
frame decides how many pixels it owns. A 512px probe finds the subject box, the
real pass runs on that crop (padded 10%), and the mask is pasted back at band
size.

| Wallpaper | probe box | single pass | two passes | xor at 50% | IoU vs `final.png` |
|---|---|---|---|---|---|
| Katana Girl | 528x580+393+0 | 40 s | 63 s | 0 px | 0.9465 -> 0.9424 |
| Star Jacket Girl | 720x515+396+65 | 34 s | 56 s | 2145 px | 0.9746 -> 0.9833 |

Katana's mask is identical at the threshold, so the crop only costs time there.
Star Jacket keeps 2145 subject pixels the uncropped pass dropped (hair, jacket
edge). Both are hand-edited afterwards anyway: the second pass buys a better
starting point, not a finished cutout.

## Traps

- **`-a` is silently a no-op on grayscale input.** Every wallpaper here is
  black-and-white art; on one channel `pymatting` refuses and rembg only warns,
  producing a mask byte-identical to running without `-a`. `-colorspace sRGB`
  alone is not enough, so the input is written with `-define png:color-type=2`.
- **Haze is alpha, not colour.** Raise `DEPTH_REFINE_LO` toward 55 to kill it;
  past that, strand tips disappear. Below ~30 the haze survives. `Close` past
  `Disk:3` starts bridging the gap between arm and torso, which is real
  background.
- **Never** call `bria-rmbg`, `birefnet-*` or `isnet-general-use` here.

## Hand-editing `final.png`

`depth-ctl` never writes `final.png`, so this is where every leftover is fixed.
`build.png` stays reproducible from `meta.json`.

```bash
D=~/.cache/eww-depth-clock/assets/Katana_Girl-8b9e2a13
cp "$D/build.png" "$D/final.png"          # start from the engine result
magick "$D/final.png" -background '#c02020' -alpha remove /tmp/check.png
```

Edit `final.png` in an alpha-aware editor, then run `depth-ctl use`. The PNG is
already the symmetric crop, so its own pixel coordinates are the ones to draw
in. Working on the alpha channel only keeps the colour pixels identical to the
wallpaper, which is what makes the seam invisible:

```bash
magick "$D/final.png" -alpha extract /tmp/alpha.png
magick /tmp/alpha.png -fill black \
  -draw "path 'M 120,80 L 220,100 L 210,220 L 100,190 Z'" /tmp/alpha-2.png
magick /tmp/alpha-2.png -blur 0x0.8 /tmp/alpha-final.png
magick "$D/final.png" \( /tmp/alpha-final.png \) -alpha off \
  -compose CopyOpacity -composite "$D/final.png"
```

- The head of `Katana Girl` sits at roughly x 0-400, y 0-450 of the 474x580 PNG.
- `-fill black -draw` removes, `-fill white -draw` adds back a speck the model
  dropped.
- A `floodfill` from a background corner clears a disconnected region at once,
  but it leaks through any 1px channel — draw a black line across the channel
  first.
- Feather after every edit (`-blur 0x0.8`), or the polygon shows as a hard edge
  next to the model's soft one.
- After replacing the wallpaper file, delete `final.png` when the old cutout no
  longer matches; it is never regenerated for you.

## New wallpaper checklist

1. `depth-ctl generate ~/Pictures/Wallpaper/<file name>` — add
   `--model isnet-anime` when hair needs it, or `--engine key --bg '#RRGGBB'`
   for flat art.
2. Check `build.png` over a flat colour before trusting it.
3. Clean it up, save it as `final.png`, run `depth-ctl use`.
4. `depth-ctl list` shows `final` as the live asset; switching away and back
   only flips a symlink.
