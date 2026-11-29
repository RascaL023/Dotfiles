# Constellia keybinding decisions

The first pass of the #13 keybinding migration is in place: hypr and niri now
call `constellia` for bar, notifications, session, capture, volume, mic and
brightness. The items below record changes to behaviour, not just the entry
point; resolved entries state the decision, open ones list the options.

Branch: `feat/constellia-keybinds`.

## 1. Brightness OSD on Noctalia — resolved

Verified live: `noctalia msg brightness-up` draws Noctalia's own OSD (the probe
captured the icon, bar and `5%`; `[osd] hide_delay_ms = 1500` controls how long
it stays). `constellia brightness up|down` therefore keeps feedback on both
shells — atlanta still shows its SwayNC bubble.

The only unsupported surface is the standalone `constellia osd brightness`
report: `noctalia msg brightness-osd` requires a value, unlike `volume-osd` and
`mic-volume-osd`, which default to the current value. No binding calls it, and
computing the percentage with `brightnessctl` would target a different backlight
device than Noctalia (observed `0` while the OSD showed `5%`), so the capability
stays atlanta-only.

Decision: migrate the brightness bindings, add no new capability.

## 2. Idle vs caffeine

`constellia idle toggle` is atlanta-only (swayidle/hypridle). Noctalia schedules
idle and lock internally and has no equivalent command; its closest surface is
`caffeine toggle`, which inhibits idle instead of disabling the idle daemon.

- **A. No-op on noctalia** — migrate `Mod+I` to `constellia idle toggle`; it
  exits 3 under noctalia and the chord does nothing there.
- **B. Dispatch to caffeine** — make `constellia idle toggle` map to
  `caffeine toggle` on noctalia. One chord, but "idle disabled" becomes
  "idle inhibited".
- **C. Separate chord** — keep `Mod+I` atlanta-only and add a distinct
  `constellia caffeine toggle` binding for noctalia.

Recommendation: **A** for this PR; choose **C** if a keep-awake chord is wanted
on both shells.

## 3. Wallpaper picker side effects — resolved

The depth clock was never a picker concern: `atlanta/verbs/wallpaper.sh` calls
`sync_depth()` inside `apply_wallpaper()`, so every atlanta `set`/`pick`/`next`
already syncs it and keeps the wallpaper index. Hypr defaults to atlanta, so
`constellia wallpaper pick` inherits both.

The real problem was niri: it runs Noctalia, but `Mod+W` still launched
`nextwall.sh`, which starts `awww`. That is a second wallpaper engine next to
the one Noctalia owns; the probe showed no awww daemon running and
`depth-ctl status` reading its wallpaper from `[noctalia]`. Noctalia also has no
depth-clock consumer here because Eww belongs to the atlanta stack.

The layer animation stayed in the hypr adapter: `rofi.pick_wallpaper()` still
arms it and now launches `constellia wallpaper pick`, so the rofi namespace
keeps its fade instead of the base slide.

Decision: both WMs bind `Mod+W` to `constellia wallpaper pick`; depth sync stays
**only in** atlanta, and no Noctalia hook is added until the depth clock runs there.

## 4. Theme picker — resolved

`Mod+T` was removed from both WMs. It pointed at
`~/.myenv/script/theme/theme-picker.sh`, which no longer exists; the old stub
under `theme.bak/` just execs `nextwall.sh`. Constellia still has
`theme palette`/`theme status`, but no picker, so the chord stays unused until
one is added. The MPD bindings (`Mod+Shift+M`/`Mod+Alt+P` on hyprland,
`Mod+Shift+P`/`Mod+Alt+P` on niri) were removed in the same pass.

## 5. Eww daemon restart

`Mod+Ctrl+X` runs `eww-ctl daemon restart` directly. Constellia's `bar restart`
reloads the island in place, not the daemon, so there is no exact capability.

- **A. Leave it atlanta-only** — the chord only makes sense when eww owns the
  bar.
- **B. Add `bar daemon restart`** — a new atlanta/constellia capability.
- **C. Map to `bar restart`** — closest existing verb, but does not restart the
  daemon.

Recommendation: **A**; revisit only if the daemon needs restarting from a
binding.

## 6. Nightlight backend — resolved

The chord now runs `constellia nightlight toggle`, which dispatches by shell:
atlanta runs its tracked `wlsunset -t 4000`, noctalia sends
`nightlight-force-toggle`. The old `bluelight-toggle.sh` wrapper is gone;
no binding starts a second nightlight daemon.

Atlanta keeps `wlsunset` on both Hyprland and Niri; there is no per-WM choice
left in the code. `nightlight status` remains shell-specific: atlanta reads the
tracked PID, while noctalia has no reader and reports unsupported.

## 7. PR closure

The keybinding PR should close #13 only if it lands after the lifecycle work
(already merged via #36). The deferred items above can either stay out of that
PR or be included once decided.

- **A. Close #13 with the current migration** — remaining decisions become
  follow-up issues.
- **B. Hold `Closes #13`** until every item above is decided and implemented.

Recommendation: **A**, with this document as the follow-up list.
