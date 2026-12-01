# Depth-clock mask tuning

How the foreground cutout is produced, which model/parameters actually buy
precision on this machine, and what is left over for a human to fix.

Read `README.md` first for the three layers and the geometry; this file is only
about the mask that becomes `~/.cache/eww-depth-clock/foreground.png`.

---

## 1. The problem this solves

`depth-ctl` used to build the cutout by keying one flat background colour with
ImageMagick (`difference` -> threshold -> floodfill -> erode). That works on
paper-textured art with a plain backdrop (`Nyx Bright.png`), and fails on
anything else:

- a busy or graded backdrop has no single colour to key out,
- a soft, atmospheric backdrop leaves a halo around the subject,
- black hair against a dark backdrop is one mass: keying keeps the backdrop
  inside the hair.

The clock is drawn *under* the cutout, so a mask that keeps background does not
look wrong on the wallpaper — it silently hides the clock digits behind pixels
that belong to the background. Precision here is about **what the mask claims**,
not about how the composite looks.

---

## 2. What the pipeline does now

Two engines, picked per build. `DEPTH_ENGINE` in
`eww/config/depth-clock.conf` is the default; `depth-ctl generate --engine …`
overrides it for one wallpaper and stores the choice in its `meta.json`.

- `key` — flat-colour keying, no model, instant. Needs `--bg <#hex>`; `--fuzz`
  and `--area` are its two knobs.
- `rembg` — AI cutout, any background. `DEPTH_MODEL` (or `--model`) picks the
  model: `u2netp` by default, `isnet-anime` for hair.

Both engines produce a mask at output width x band, then share the same tail:
coverage sanity check, horizontal crop centred on the screen centre, and
`CopyOpacity` onto the band. Only the band is ever masked, so nothing below
`DEPTH_BAND_HEIGHT` costs anything.

### One directory per wallpaper, one owner per file

```text
~/.cache/eww-depth-clock/
  foreground.png              symlink to the live wallpaper's cutout
  assets/<slug>/build.png     what the engine produced, disposable
  assets/<slug>/final.png     the hand-cleaned cutout, never written by depth-ctl
  assets/<slug>/meta.json     inputs of the build (wallpaper, engine, params)
```

`<slug>` is the file name plus 8 hex digits of the wallpaper path, so the
folder survives an edit of the image itself: `<hash>` used to include mtime and
size, which meant every retouch produced a new entry and orphaned the cleaned
one.

Changing wallpaper costs **a symlink flip** (measured 0.09 s), not a rebuild:
`depth-ctl wallpaper` checks the directory, links `final.png` (or `build.png`)
to `foreground.png` (the fixed path `depth-clock.yuck` reads) and opens the
window. A build only happens when the directory has no cutout at all.

`meta.json` stores a signature: wallpaper path, mtime/size, output geometry,
engine, model, flags, working width and clean-up numbers. A mismatch means the
build is stale and `build.png` is rebuilt; `final.png` is never part of that
comparison, so replacing the wallpaper file does not silently throw the
hand-work away — delete `final.png` yourself when you want a fresh cutout.

### Knobs

| Setting | Default | What it does |
|---|---|---|
| `DEPTH_ENGINE` | `rembg` | engine for a build without `--engine` |
| `DEPTH_MODEL` | `u2netp` | rembg model for a build without `--model` |
| `DEPTH_KEY_BG` | empty | default `--bg` for the `key` engine |
| `DEPTH_KEY_FUZZ` / `DEPTH_KEY_AREA` | `5` / `1000` | default keying knobs |
| `DEPTH_REMBG_FLAGS` | `-a -af 250 -ab 5 -ae 6` | extra rembg flags |
| `DEPTH_REMBG_WIDTH` | `2048` | widest frame handed to the model |
| `DEPTH_REMBG_MEM_MB` | `3400` | hard memory ceiling for inference |
| `DEPTH_REFINE_LO` | `40` | alpha at or below this becomes transparent |
| `DEPTH_REFINE_HI` | `75` | alpha at or above this becomes solid |
| `DEPTH_REFINE_CLOSE` | `2` | close radius that fills background slivers |

`depth-ctl status` reports the engine of the live cutout; `depth-ctl list`
shows it for every stored wallpaper.

---

## 3. The machine budget

This box has **5.6 GB RAM and no swap**, so an over-sized inference does not
just fail, it takes the session down. Every number below was measured with a
`VmHWM` poller on a 1366x768 output (`Katana Girl.jpg`, 7680x4320 source).

| Model | Model canvas | Input | Flags | Time | Peak RSS | Exit |
|---|---|---|---|---|---|---|
| `u2netp` | 320 | 1366x768 | - | 7.3 s | 442 MB | 0 |
| `u2netp` | 320 | 1366x768 | `-om` | 6.6 s | 445 MB | 0 |
| `u2netp` | 320 | 1366x768 | `-dc` | 7.6 s | 592 MB | 0 |
| `u2netp` | 320 | 1366x768 | `-a` | 8.6 s | 805 MB | 0 |
| `u2netp` | 320 | 1366x768 | `-a -af 250 -ab 5 -ae 6` | 8.8 s | 806 MB | 0 |
| `u2netp` | 320 | 1366x768 | `-a -ppm` | 23.6 s | 802 MB | 0 |
| `u2netp` | 320 | 2048x1152 | - | 7.1 s | 456 MB | 0 |
| `u2netp` | 320 | 2048x1152 | `-om` | 6.4 s | 432 MB | 0 |
| `u2netp` | 320 | 2048x1152 | `-dc` | 8.7 s | 771 MB | 0 |
| `u2netp` | 320 | band 1366x700 | - | 6.9 s | 439 MB | 0 |
| `u2netp` | 320 | crop 640x480 | `-a` tight `-om` | 22.0 s | 430 MB | 0 |
| `u2net` | 320 | 1366x768 | - | 128.9 s | 888 MB | 0 |
| `isnet-anime` | 1024 | 1366x768 | - | 208.4 s | 1055 MB | 0 |
| `isnet-anime` | 1024 | 1366x768 | `-dc` | 210.5 s | 1087 MB | 0 |
| `bria-rmbg` | 1024 | crop 640x480 | `-a` tight `-om` | 382.3 s | **4238 MB** | **137 (OOM)** |

Wall-clock times here are from one measurement session; a later run of the same
`u2netp` command took ~19 s, so read them as relative costs, not constants. The
ImageMagick resize of a 7680x4320 source adds ~12 s on top of every build.

Two facts follow and they decide everything:

1. **Input resolution is nearly free, model resolution is not.** `u2netp` costs
   the same at 1366 and 2048 because it resamples to a 320x320 canvas; the extra
   pixels only add compositing work. Feeding it an 8K frame buys nothing but
   RAM.
2. **Only up to ~1.1 GB is safe here.** `bria-rmbg` needs 4.2 GB for a 640x480
   crop and gets OOM-killed. `birefnet-*` is larger still, so the whole 1024
   BiRefNet/BRIA family is out on this machine regardless of quality.

`u2net` is the same 320 canvas as `u2netp` with a 176 MB checkpoint: ~18x the
cost for a similar look, so it is not worth a slot.

---

## 4. Why 320px models cannot cut hair

`u2netp` sees the whole frame through a 320x320 thumbnail. At 1366 wide, one
model pixel is ~4 screen pixels; the soft backdrop and the black hair land on
the same model pixel, so the mask comes back as one blob with:

- a **haze** just outside the silhouette, where background is kept at ~0.9
  alpha (over a red background test it reads as a wide grey veil), and
- **slivers** of background showing through the hair, because individual
  strands are far below one model pixel.

This is a model-capacity limit, not a tuning one. If you need per-strand
accuracy on this hardware, the answer is a 1024 model (`isnet-anime`) or an
external machine, not more flags.

### What a crop buys and what it costs

`u2netp` resamples whatever it is given to 320x320, so the subject's share of
the frame decides how many of those pixels are its own. `depth-ctl` therefore
runs the model twice: a 512px probe finds the subject box, the real pass runs on
that crop (padded 10%) and the mask is pasted back at full band size.

Measured on the same two wallpapers (1366x580 band, `u2netp`, `-a` trimap):

| Wallpaper | probe box | single pass | two passes | xor at 50% | IoU vs `final.png` |
|---|---|---|---|---|---|
| Katana Girl | 528x580+393+0 | 40 s | 63 s | 0 px | 0.9465 -> 0.9424 |
| Star Jacket Girl | 720x515+396+65 | 34 s | 56 s | 2145 px | 0.9746 -> 0.9833 |

Katana's mask comes out identical at the 50% threshold, so the crop only costs
time there. Star Jacket gains 2145 subject pixels the uncropped pass dropped
(hair and jacket edge) and lands closer to the hand-cleaned cutout. Both end up
hand-edited anyway: the extra pass is paid once per wallpaper to give the editor
a better starting point, not to remove the edit.

---

## 5. Which rembg flags actually matter

- `-om` (`--only-mask`) — returns the mask instead of the composited RGBA. All
  we need, cheapest path, and lets the tail do the alpha work in one place.
- `-a` (`--alpha-matting`) plus `-af/-ab/-ae` — the trimap thresholds and erode
  size for the closed-form matting. This is what keeps strand tips soft instead
  of hard-clipped. Measured cost on `u2netp`: +0.3 s / +360 MB.
- `-dc` (`--decontaminate`) — removes background colour left on soft edges. It
  does not fix the haze (the haze is alpha, not colour); the level in section 6
  does. Skipped: `-a` already produces the cleaner edge.
- `-ppm` (`--post-process-mask`) — morphological polish of the mask. Measured
  at 23.6 s on `u2netp` (3.5x the baseline) for a change the close in section 6
  reproduces in milliseconds. Skipped.
- `-vm` (`--vitmatte`) — a second 1024 model on top of the first. With
  `isnet-anime` already at ~1.1 GB and 3.5 min, this cannot fit here.

### Gotcha: `-a` is silently a no-op on grayscale input

Every wallpaper in this repo is black-and-white art. On a single-channel image
`pymatting` refuses and rembg only warns:

```
UserWarning: Expected RGB image of shape (?, ?, 3), but image.shape is (768, 1366)
```

The output is then **byte-identical to running without `-a`** (verified by
md5). `magick -colorspace sRGB` alone is not enough — ImageMagick keeps the
file grayscale. The engine therefore writes the inference input with
`-define png:color-type=2` to force three channels. If you run rembg by hand on
these wallpapers, do the same or your matting flags do nothing.

---

## 6. The clean-up that makes it precise

Applied to the model mask, before the shared crop/composite tail:

```
-level 40%,75%              # haze -> transparent, solid stays solid
-morphology Close Disk:2    # fill background slivers inside the hair
-morphology Erode Disk:1    # drop the 1px background fringe
-blur 0x0.8                 # feather
```

Why a level and not a threshold: a threshold throws away the soft strand tips
that `-a` just recovered, and turns the outline into a staircase. The level
keeps a linear ramp between `LO` and `HI`, so mid-alpha pixels survive where
they are genuine (thin strands) and vanish where they are the model hedging
(the haze).

Measured effect on the 1366 band, counting red pixels that survive inside the
hair box when composited over pure red: `u2netp` alone 14203 -> after level at
40/75 the haze is gone at the same silhouette; adding `Close Disk:2` removes the
interior slivers without moving the outline. Raising `LO` past ~55 starts
eating strand tips; going below ~30 leaves haze. `Close` past `Disk:3` starts
bridging the gap between arm and torso, which is real background.

---

## 7. Candidates

Ranked by precision actually observed, all at 1366x768, all reproducible with
the exact command shown. `PREVIEW` means the 300x340 crop around the head,
composited over a flat colour so that alpha is visible.

| # | Model + flags | Clean-up | Time | Peak | Verdict |
|---|---|---|---|---|---|
| **A** | `isnet-anime -a -af 250 -ab 5 -ae 6 -om` | level 40/75, close 2, erode 1, blur 0.8 | ~210 s | 1.09 GB | **best**: hair reads as hair, haze gone, interior slivers gone |
| B | `u2netp -a -af 250 -ab 5 -ae 6 -om` | level 40/75, close 2, erode 1, blur 0.8 | ~9 s | 0.81 GB | good silhouette, softer strands, more haze to kill |
| C | `u2netp -om` | threshold 45%, blur 0.5 | ~7 s | 0.44 GB | crisp but blocky outline; only as a fast stand-in |
| - | `bria-rmbg` / `birefnet-*` | - | - | >4 GB | not usable: OOM-killed here |

Reproduce A exactly as the pipeline does:

```bash
magick "Katana Girl.jpg" -resize "1366x768^" -gravity center -extent 1366x768 \
  +repage -crop 1366x580+0+0 +repage -colorspace sRGB \
  -define png:color-type=2 /tmp/in.png
systemd-run --user --scope -q -p MemoryMax=3400M -- \
  rembg i -m isnet-anime -a -af 250 -ab 5 -ae 6 -om /tmp/in.png /tmp/mask.png
magick /tmp/mask.png -level "40%,75%" -morphology Close Disk:2 \
  -morphology Erode Disk:1 -blur 0x0.8 /tmp/mask-refined.png
magick /tmp/in.png /tmp/mask-refined.png -alpha off -compose CopyOpacity \
  -composite /tmp/cutout.png
```

Or just let the tool do it:

```bash
depth-ctl generate "Katana Girl.jpg"   # DEPTH_ENGINE/DEPTH_MODEL + the knobs above
depth-ctl generate "Katana Girl.jpg" --model isnet-anime
```

---

## 8. When the engine still gets it wrong

Both engines leave something to fix on this art, and the fix belongs on the PNG,
not on the config: `depth-ctl` treats `final.png` as the hand-cleaned cutout and
never writes it, while `build.png` stays reproducible from `meta.json`.

```bash
D=~/.cache/eww-depth-clock/assets/Katana_Girl-8b9e2a13
cp "$D/build.png" "$D/final.png"    # start from the engine result
```

Edit `final.png` in any alpha-aware editor (GIMP, Krita) and run
`depth-ctl use` afterwards. The PNG is already the symmetric crop, so its own
pixel coordinates are the ones to draw in.

Working only on the alpha channel keeps the colour pixels byte-identical to the
wallpaper, which is what makes the seam invisible:

```bash
# look at the current alpha over a flat colour
magick "$D/final.png" -background '#c02020' -alpha remove /tmp/check.png

# pull the alpha out, draw on it (black removes, white adds), put it back
magick "$D/final.png" -alpha extract /tmp/alpha.png
magick /tmp/alpha.png -fill black \
  -draw "path 'M 120,80 L 220,100 L 210,220 L 100,190 Z'" /tmp/alpha-2.png
magick /tmp/alpha-2.png -blur 0x0.8 /tmp/alpha-final.png
magick "$D/final.png" \( /tmp/alpha-final.png \) -alpha off \
  -compose CopyOpacity -composite "$D/final.png"
```

Practical notes from doing this on `Katana Girl.jpg`:

- The head sits at roughly x 0-400, y 0-450 of the 474x580 PNG.
- `-fill black -draw` only removes; a stray speck inside the hair needs
  `-fill white -draw "circle ..."` to add it back.
- On the alpha copy, a `floodfill` from a background corner removes a whole
  disconnected region at once, but it leaks through any 1px channel the model
  left open — draw a black line across the channel first.
- Feather after every manual edit (`-blur 0x0.8`), otherwise the hand-drawn
  polygon shows as a hard edge next to the model's soft one.
- `final.png` is not regenerated: after changing the wallpaper file, delete it
  when the old cutout no longer matches the new image.
- Everything that changes the parameters instead (engine, model, `-level`,
  `Close`) belongs in a `generate` run, not in a hand edit; section 7 ranks the
  candidates.

---

## 9. Safety rules for this machine

- **No swap.** Peak RSS is the whole budget; the desktop itself needs ~1.4 GB.
- Every inference runs through `run_guarded`, which puts it inside a
  `systemd-run --user --scope -p MemoryMax=…` scope when the session supports
  one. Over the cap the kernel kills the scope, not the session. Verified
  available here; `DEPTH_REMBG_MEM_MB=0` disables it (not recommended).
- Never call `bria-rmbg`, `birefnet-*` or `isnet-general-use` here: measured
  above or modelled beyond 4 GB. `isnet-anime` is the largest model that fits.
- `DEPTH_REMBG_WIDTH` caps the frame at 2048. A 4K wallpaper is scaled down
  before inference and the mask is scaled back — free, because the model
  resamples to its own canvas anyway.
- Only the band is masked, so a long run never touches the full 8K frame.

---

## 10. Checklist for a new wallpaper

1. Put the image in `~/Pictures/Wallpaper/`, set it with `awww` (or Noctalia).
2. `depth-ctl generate ~/Pictures/Wallpaper/<file name>` — add
   `--model isnet-anime` when the hair needs it, or `--engine key --bg '#RRGGBB'`
   for flat art. Expect tens of seconds for `u2netp` (the resize of an 8K source
   is a large part of it), minutes for `isnet-anime`.
3. Look at `build.png` over a flat colour (section 8) before trusting it.
4. Clean it up in an editor and save it as `final.png` next to it.
5. `depth-ctl use` and confirm the clock is visible everywhere the character is
   not. `depth-ctl list` shows `final` as the live asset; switching away and
   back only flips a symlink.
6. If the result is wrong in a way section 7 cannot fix, redo the hand edit
   (section 8); no config entry needs updating.
