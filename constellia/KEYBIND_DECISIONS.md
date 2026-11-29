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

## 2. Idle — resolved

`Mod+I` now runs `constellia idle toggle` on both WMs. atlanta starts and stops
its tracked swayidle; noctalia runs its own idle manager, and because it has no
idle-toggle IPC, constellia flips `enabled` on the three `idle.behavior.*`
entries (lock 300 s, screen-off 330 s, suspend 600 s) with
`noctalia msg config-set`, which persists to `settings.toml` and reloads
immediately.

`caffeine` was dropped: an inhibitor does nothing while Noctalia's behaviors are
disabled, and once they are enabled `idle toggle` already owns them. The
noctalia switch is persistent across restarts; swayidle stays transient.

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

## 5. Eww daemon restart — resolved

`Mod+Ctrl+X` was removed together with `Mod+X` and `Mod+D`: those panels only
exist in the atlanta stack, and no `bar daemon restart` capability was added.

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
