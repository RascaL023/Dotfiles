# constellia

One entry point that answers one question — *which shell is active on this
WM?* — and then routes each capability to the tool that owns it. It is not a
daemon, a bar, or a replacement for `atlanta`, `rofi-ctl`, `eww-ctl`,
`noctalia-ctl`, or `matugen-ctl`.

A **shell** is the set of desktop surfaces that must not be doubled: bar,
notification daemon, OSD, lock screen, wallpaper engine. `atlanta` and
`noctalia` are the two shells. `none` is the bare-WM choice: neither stack
starts and every shell capability exits `3`. The choice is **per WM**:
Hyprland can run noctalia while niri runs atlanta or none on the same machine.

Keybinding decisions and follow-ups: [`KEYBIND_DECISIONS.md`](KEYBIND_DECISIONS.md).

## Status

Implemented: per-WM shell state, `shell use|select|switch|start|stop|status`, the
capability matrix, `theme palette`/`theme apply`/`theme sync-noctalia`/
`theme status`/`feel`, source-aware Noctalia routing, targeted rendering,
`status`, `doctor`, `--dry-run`, install and completions.

Autostart in both WMs now goes through `constellia shell start`
(`hypr/config/core/autostart.lua`, `niri/conf/core/autostart.kdl`). The #13
keybind migration is in place: hypr and niri route the shell surfaces through
this CLI, and the behaviour decisions live in `KEYBIND_DECISIONS.md`.
`current-status.json` is no longer written;
`constellia theme status [--json]` reports on demand instead.

## Install

```bash
constellia/install.sh --dry-run   # show the two links
constellia/install.sh             # ~/.local/bin/constellia + fish completion
constellia/install.sh --remove    # remove only links back into this checkout
```

`BIN_DIR` and `FISH_COMPLETION_DIR` move the destinations.

## Usage

```bash
constellia <capability> <verb> [args...]
constellia shell use|select|switch|start|stop|status
constellia status | doctor | help
```

| Capability | Verbs | atlanta | noctalia |
|---|---|---|---|
| `launcher` | `apps`, `run`, `window`, `toggle` | `rofi-ctl` | `panel-toggle launcher`, `window-switcher` |
| `notifications` | `toggle`, `dnd [on\|off]`, `clear` | `swaync-client` | `panel-toggle control-center notifications`, `notification-dnd-*`, `notification-clear-active` |
| `screenshot` | `region`, `screen`, `window`, `annotate` | `atlanta screenshot` (`annotate` unsupported) | `screenshot-*` |
| `color` | `pick` | `atlanta color` | same: `atlanta color` (neither shell owns a picker) |
| `wallpaper` | `set`, `next`, `prev`, `random`, `pick`, `status` | `atlanta wallpaper` | `wallpaper-*`; `pick` opens `panel-toggle wallpaper` |
| `session` | `lock`, `menu`, `logout`, `reboot`, `poweroff`, `dpms off\|on` | `atlanta session` | `session *`, `dpms-*`, `panel-toggle session` |
| `idle` | `toggle`, `status` | `atlanta idle` (swayidle) | native `idle.behavior.*` via `config-set` |
| `nightlight` | `toggle`, `status` | `atlanta nightlight` | `nightlight-force-toggle`; `status` unsupported |
| `volume` | `up`, `down`, `mute` | `atlanta volume` | `volume-*` |
| `mic` | `toggle` | `atlanta mic` | `mic-mute` |
| `brightness` | `up`, `down` | `atlanta brightness` | `brightness-*` |
| `bar` | `show`, `hide`, `toggle`, `status`, `use`, `switch` | `atlanta bar` | `bar-*`, `status`; `use`/`switch` unsupported |
| `bar.panel` | `toggle <panel>` | `atlanta bar.panel` | unsupported |
| `osd` | `volume`, `mic`, `brightness` | `atlanta osd` | `volume-osd`, `mic-volume-osd`; `brightness` unsupported |
| `theme` | `palette [source] [--engine matugen\|noctalia] [options]`, `status [--json]` | both engines | both engines |
| `feel` | `<profile>` | `matugen-ctl feel --wm` | same: feel always belongs to matugen |

With `none` recorded, every capability in the table except `theme` and `feel`
exits `3` (`not supported on the none shell`) without calling a backend.
`theme` and `feel` are not shell surfaces and keep working under `none`.

Examples:

```bash
constellia notifications toggle
constellia launcher apps
constellia volume up
constellia wallpaper next
constellia theme palette ~/Pictures/Wallpaper/moon.png
constellia theme palette kanagawa-dragon-lotus/blueprint/dark.json --target terminal
constellia theme apply kanagawa-dragon-lotus --mode dark
constellia theme sync-noctalia
constellia theme status --json
constellia feel default
constellia shell switch noctalia
constellia shell switch none        # bare WM: stop both stacks, record none
constellia --dry-run screenshot region
constellia status --json
```

### Options

| Option | Effect |
|---|---|
| `--dry-run`, `CONSTELLIA_DRY_RUN=1` | Print `[dry] <argv>` and run nothing |
| `--wm hypr\|niri` | Override WM detection (`CONSTELLIA_WM` / `CONSTELLIA_SESSION` also work) |
| `--json` | JSON output for `status` and `doctor` |
| `-h`, `--help` | Usage |

Options are read until the capability; after it, `-` arguments belong to the
verb (`constellia bar status --provider eww`).

### Exit codes

| Code | Meaning |
|---|---|
| `0` | ok |
| `1` | failed, or the shell is not running |
| `2` | usage |
| `3` | unsupported on the active shell (including `none`), or WM `unknown` |
| `4` | `shell switch` refused before starting anything (notification bus still owned) |
| `127` | a backend is missing |

## Shell state

```text
${XDG_STATE_HOME:-$HOME/.local/state}/constellia/
├── shell/
│   ├── hypr      # "noctalia", "atlanta" or "none"
│   └── niri      # independent
└── theme         # variant=dark, updated=<epoch>
```

One word plus newline, written atomically with one rename. A missing file means
`atlanta` (the stack this repo starts without constellia); `none` means the
bare WM, with no stack; an unknown value is also `atlanta`, flagged
`state-invalid` by `status` and `doctor`. Nothing is copied from atlanta: its
wallpaper index and bar provider stay its own.

`shell use <shell>` changes the preference for this WM only. `shell switch`
stops the other stack, starts the target, proves it answers, and only then
writes state. `shell start`/`stop` act on the recorded shell, never switch
silently, and never write state. With `none`, `shell start` starts nothing and
`shell stop` stops nothing; both exit `0`, so autostart stays a no-op.

`shell select` is the interactive front end: it opens `rofi-ctl shell` (the
three Noctalia / Atlanta / Bare cards) with the active shell highlighted, waits
for rofi to exit, maps `Noctalia`→`noctalia`, `Atlanta`→`atlanta` (the older
`Native` label is still accepted) and `Bare`→`none` (the `None` label is also
accepted), then runs the same
`shell switch` path. Cancelling (`Esc`, rofi exit 1) is a success that changes
nothing; selecting the recorded shell prints `already` and does nothing. Rofi
handles presentation only — `rofi-ctl` never learns about shells.

`switch` to noctalia runs, in order: `atlanta stop` → wait for
`org.freedesktop.Notifications` to be free (3 s) → `noctalia -d` → poll
`noctalia msg status` (10 s) → write state. If the bus is still owned the
switch exits `4` with the owner PID; if it cannot be queried at all it also
exits `4`. Both cases restore atlanta first, so a failed switch never leaves
the session without a shell. A noctalia start or readiness failure restores
atlanta the same way, and a failed atlanta start restores noctalia. If noctalia
is already running (hybrid session), the leftover atlanta stack is stopped and
the daemon is adopted instead of refusing the switch.

`shell start` refuses with exit `4` when the other shell is already alive
(noctalia while the WM records atlanta, or an atlanta stack while it records
noctalia), because starting both would race for the notification bus. It
suggests `constellia shell switch <running shell>` instead.

`switch` to atlanta sends `SIGTERM` to `(^|/)noctalia$`, polls 5 s, then
`SIGKILL`, then starts atlanta. The match is argv0-based because the Nix
wrapper's `comm` is `.noctalia-wrapp`, and it accepts both `noctalia` (session
start) and an absolute path (`noctalia -d` daemonizes that way). Liveness and
drift use the same pattern; the atlanta stack is matched by argv0 too, since
its `comm` is `.eww-wrapped`. `switch` to `none` stops both stacks
(`atlanta stop`, then noctalia's TERM/poll/KILL) so a hybrid session is cleaned
up too, and writes state only after both are gone. If a stop fails, state is
unchanged, the previous shell is restored, and it exits `1`.

Timing knobs, mainly for tests: `CONSTELLIA_BUS_TIMEOUT_MS` (3000),
`CONSTELLIA_NOCTALIA_TIMEOUT_MS` (10000), `CONSTELLIA_STOP_TIMEOUT_MS` (5000).

## Theme and feel

`constellia theme palette <source>` is the flipper. It renders through the
engine named by `--engine matugen|noctalia` (default `matugen`), flips
`theme/palette/current` to `generated/<engine>/<name>`, then reloads the
consumers. The recorded shell never decides the engine; Noctalia's GUI hook now
calls `theme sync-noctalia`, which routes each active palette to its owner.

Engines only render: `matugen-ctl palette …` writes
`generated/matugen/<name>`, `noctalia-ctl palette …` writes
`generated/noctalia/wallpaper-based`. Neither touches `current`.

| Option | Effect |
|---|---|
| `--engine matugen\|noctalia` | renderer; default `matugen` |
| `-l`, `--list` | print reloadable consumers, render nothing |
| `--list-targets` | print render target groups and template names |
| `--target <grup\|template>` | render only selected templates (repeatable) |
| `-N`, `--no-reload` | flip `current` without reloading |
| `-n`, `--dry-run` | print engine argv, flip and reload plan |
| `-s`, `--scheme <nama>` | scheme for an image source; the valid names come from the selected engine |
| `-m`, `--mode <light\|dark>` | palette mode for an image source |
| `--from-shell` | Noctalia only: render the palette the shell resolved |
| `-b`, `--pure-black` | Noctalia only: OLED surface ramp |
| consumer names (`kitty`, `css`, …) | reload only those |

A reload-only call (`theme palette` with no source) does not call an engine.

### Ownership and routing

There are two coexisting workflows; one palette source has one owner:

| Active source | External-app renderer | Noctalia shell |
|---|---|---|
| Matugen named theme (custom palette with `matugen/core/palette/<name>/blueprint/<mode>.json`) | Matugen | Noctalia from Porter's custom palette |
| Wallpaper, community, builtin, or custom palette without a matching blueprint | Noctalia (`--from-shell`) | Noctalia from its resolved palette |

`constellia theme apply <theme> --mode <dark|light>` applies a named Matugen
theme: it validates the blueprint, runs `matugen-ctl porter <theme>` to publish
`~/.config/noctalia/palettes/<theme>.json`, renders external apps through
Matugen, selects that custom palette and mode over supported Noctalia IPC
(`color-scheme-set custom <theme>`, `theme-mode-set <mode>`), then flips
`current` and reloads consumers. When Noctalia is not running, Porter and
Matugen still render and publish; only IPC is skipped.

`constellia theme sync-noctalia` is the `post_hook` of
`noctalia/sync.toml`. It reads `noctalia msg color-scheme-get` and
`noctalia msg theme-mode-get`, validates both, and never changes the active
Noctalia palette. A named custom palette with a matching blueprint for the
active mode routes to Matugen; every other source invokes the existing
`constellia theme palette --from-shell --engine noctalia` fallback. A failed
Matugen render never falls back to Noctalia. A shared non-blocking lock
(`theme.lock`) prevents concurrent applies and stops a hook fired mid-apply
from rendering an intermediate state.

### Targeted rendering

`--target` selects which templates are rendered, independent of consumer
arguments (which select what is reloaded) and `-N` (which skips reload):

```bash
constellia theme palette <blueprint.json> --target terminal
constellia theme palette <blueprint.json> --target syntax --target nvim
constellia theme palette --list-targets
```

Groups: `terminal` (`kitty`, `foot`, `alacritty`), `syntax` (`nvim`,
`yazi-tmtheme`), `desktop` (`css`, `scss`, `rasi`), `compositor` (`hypr`,
`niri`), `tools` (`lazygit`, `herdr`, `cava`, `hermes`, `wal`, `yazi`), plus
`gtk` (colour-only declarations for named Matugen themes; fonts stay in feel).
Individual names are also accepted. Omitting `--target` keeps the full-render
default.

Partial renders merge into a complete published output of the same engine,
palette, variant and source hash, tracked by a sidecar manifest at
`generated/.meta/<engine>/<name>.meta`. Unselected outputs stay intact. If no
complete baseline exists or the source/variant differs, the render is refused
with an actionable error rather than activating a mixed or half-written theme.
Publication validates the merged candidate and rolls back on failure; `current`
only flips after success.

The `hermes` consumer touches `~/.hermes/skins/constellia.yaml` (a one-time
symlink to `theme/palette/current/hermes/constellia.yml`) when the gateway is
running; the gateway emits `skin.changed` only if `constellia` is the active
skin. `my-palette.yaml` is never touched.

The `wal` consumer also flips pywalfox's own mode: it reads `special.background`
from the rendered `wal/colors.json` (light above ~50% luma, dark below) and runs
`pywalfox light|dark` before `pywalfox update`. pywalfox chooses its browser
template from that mode, not from the palette, so without this a palette flip
keeps the old chrome and only repaints the accents (issue #40).

`theme status` derives everything it can instead of storing it:

| Fact | Source |
|---|---|
| engine, palette | `readlink theme/palette/current` → `generated/<engine>/<name>` |
| feel | `readlink theme/feel/current` → `generated/<profile>` |
| variant | `constellia/theme` (`variant=dark`), written after a matugen render with a source |

`theme status --json` prints `{engine, palette, variant, feel, wm, shell}`;
fields are `null` when the store is missing. For matugen, an explicit `--mode`
sets the variant; without it, a blueprint name ending in `-dark`/`-light` sets
it and an image defaults to `dark`. Noctalia never records a variant: one
render carries both modes, so every noctalia render clears it instead of
keeping a stale one, `--mode` included. A reload (`theme palette` with no
source), `--list`, or `-n` writes nothing.

`constellia feel <profile>` calls `matugen-ctl feel <profile> --wm <wm>`, flips
`theme/feel/current`, then reloads eww/waybar/swaync and the WM's feel file.
Feel is not mapped onto Noctalia: its own radius/font/shadow settings stay in
Noctalia's `settings.toml`.

## Delegation

The atlanta side delegates to `atlanta` instead of re-implementing it: it owns
the wallpaper index, the tracked `swayidle`/`wlsunset`/`wlogout` processes, and
the SwayNC OSD bubble. `CONSTELLIA_SCREENSHOT_DIR` is forwarded as
`ATLANTA_SCREENSHOT_DIR` for `screenshot`.

The noctalia side calls `noctalia msg …` directly. Those commands need a
running shell; a dead daemon fails with its own message and there is no silent
fallback to atlanta.

`idle` follows the active shell instead of delegating: atlanta starts and stops
a tracked `swayidle`, while noctalia flips `enabled` on its own
`idle.behavior.*` entries with `noctalia msg config-set` (Noctalia has no
idle-toggle IPC). The noctalia switch is persisted in `settings.toml` and
reloaded immediately, so it survives a restart, unlike the transient swayidle
process. `idle status` prints `running`/`stopped` on atlanta and one
`<behavior>=<true|false>` line per behavior on noctalia.

Backend lookup: `$CONSTELLIA_BACKEND_DIR/<name>`, then this checkout
(`../atlanta`, `../rofi`, `../noctalia`, `../matugen`), then `PATH`. `noctalia`
is never taken from the checkout.

## Known caveats

Panel ids were verified against Noctalia 5.4.1 on a live niri session:
`control-center notifications`, `launcher` (context `/` starts run mode),
`wallpaper`, and `session`. An unknown id makes `noctalia msg panel-toggle`
fail with the available id list, and constellia forwards that failure instead
of falling back.

`osd brightness` stays atlanta-only: `noctalia msg brightness-osd` requires an
explicit value, and constellia does not read the backlight just to report it.
`osd volume` and `osd mic` map to `volume-osd` / `mic-volume-osd`, which report
the current value with no argument.

## Tests

```bash
python3 -m unittest discover -s constellia/tests -p 'test_*.py'
```

Every backend is a fake in a temporary directory, so no compositor, Noctalia,
atlanta, or D-Bus is required. The suite covers the capability matrix, state
per WM, switch ordering and failure paths, `shell select` (choice, cancel,
unknown label, active shell), the `none` bare-WM state and its unsupported
capabilities, idempotency, dry-run, JSON output, theme derivation and palette
routing, and the installer.
