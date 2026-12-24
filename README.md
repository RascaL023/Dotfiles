# Dotfiles

Personal Linux dotfiles: every config lives in this repo (`~/.dotfile`) and is
symlinked back into `~/.config/<tool>`. One repo, one source of truth, no
drift between machines.

The theming layer ([matugen](https://github.com/InioX/matugen)) lives in
[`matugen/`](matugen) and paints every tool from a single color source — either
a wallpaper or a hand-written palette. A second engine, [`noctalia/`](noctalia),
renders Noctalia templates from a token map into the same palette store.
[`constellia/`](constellia) is the flipper: it picks the engine, flips the
shared `current` symlink and reloads consumers.

Desktop actions go through [`atlanta/`](atlanta): one CLI that routes the
launcher, bar, notifications, screenshots, session, idle, nightlight, and
wallpaper to the native tool that already owns them. It is a router, not a
shell — no daemon, no config, no duplicated state.

Which desktop shell owns a session is decided by
[`constellia/`](constellia): atlanta and Noctalia both provide a bar, a
notification daemon, an OSD and a lock screen, so one of them is recorded per
compositor (`hypr`, `niri`) and every capability is routed to that one. The
switch is explicit, and it hands the notification bus over before writing
state.

> **No compositor lock-in.** The repo ships a `hypr/` config because that is what
> is being used right now, but nothing in it, in the sync script, or in the
> theming pipeline depends on Hyprland. Any Wayland/X11 setup works.

---

## Repository layout

```text
~/.dotfile
├── .synchronizer/          # the link/restore/status script + local state
├── tools.list              # which tools the synchronizer manages
├── matugen/                # theming engine: configs, templates, palettes
│   ├── core/feel/          #   rasa: profiles/<profil>/{apps,hypr,niri}.json
│   ├── core/palette/       #   color templates, one dir per source
│   │   ├── wallpaper-based/
│   │   │   ├── config.toml #   wallpaper-derived theme (Material You)
│   │   │   └── template/   #   templates for the wallpaper flow
│   │   └── kanagawa-dragon-lotus/
│   │       ├── blueprint/  #   hand-written palette JSON (see its README)
│   │       ├── template/   #   templates for the fixed palette
│   │       └── config.toml #   renders the fixed palette
│   ├── README.md           # entry point, flows, and docs index
│   └── docs/               # theming docs
├── hypr/                   # compositor config (Lua)
│   └── docs/               #   migrasi 0.57 + backlog fitur yang belum dipakai
├── noctalia/               # palette engine: Noctalia templates + noctalia-ctl
│   ├── noctalia-ctl        #   entry point (`palette …`), render only
│   └── docs/               #   template skill + verified engine limits
├── atlanta/                # desktop CLI: launcher, bar, session, wallpaper
├── constellia/             # theme flipper + shell router: atlanta ↔ noctalia, one per WM
├── shell/                  # LS_COLORS statis + loader fish/bash
├── nvim/ kitty/ foot/ alacritty/ …   # one directory per tool
└── AGENTS.md               # rules for AI agents working in this repo
```

---

## Included configs

The authoritative list is [`tools.list`](tools.list); this table explains what
each entry is.

| Tool | What it is | Themed by |
|---|---|---|
| `kitty` | GPU terminal emulator | both flows (`kitty/theme.conf`) |
| `foot` | Lightweight Wayland terminal | both flows (`foot/theme.ini`)¹ |
| `alacritty` | GPU terminal emulator | both flows (`alacritty/theme.toml`); feel (`alacritty/feel.toml`) |
| `cava` | Audio visualizer | both matugen flows + Noctalia (`cava/theme`) |
| `hypr` | Hyprland compositor | both flows (`hypr/theme.lua`); feel (`hypr/feel.lua`) |
| `niri` | Scrollable-tiling Wayland compositor | both flows (`niri/palette.kdl`); feel (`niri/feel.kdl`) |
| [`waybar`](waybar/README.md) | Status bar | both flows, GTK CSS (`css/theme.css`) + feel font (`css/waybar-font.css`), config per sesi via `waybar-ctl` |
| `eww` | Widget system | both flows, SCSS (`scss/theme`); feel (`scss/feel`) |
| `wlogout` | Logout menu | both flows, GTK CSS (`css/theme.css`) |
| `swaync` | Notification daemon + control center | both flows, GTK 4 CSS (`css/theme.css`) |
| [`rofi`](rofi/README.md) | App launcher | both flows (`rasi/theme.rasi`); feel (`rasi/feel.rasi`) |
| `nvim` | Neovim editor | both flows (`nvim/theme.lua`) |
| `yazi` | Terminal file manager | both flows, colors only (`yazi/flavor.toml`)² |
| `lazygit` | Terminal Git UI | both flows (`lazygit/config.yml`) |
| `herdr` | Terminal multiplexer | both flows (`herdr/config.toml`) |
| `hermes` | Terminal agent (skin di `~/.hermes`, bukan config tersinkron) | both flows + Noctalia (`hermes/constellia.yml` → symlink `~/.hermes/skins/constellia.yaml`)³ |
| [`shell/fish`](shell/README.md) | Loader fish: `LS_COLORS` + hook `conf.d` | statis: `shell/ls-colors` (slot ANSI) |
| `shell/bash/bashrc` | Startup bash | statis: `shell/ls-colors` (slot ANSI) |
| `matugen` | The theming engine itself | — |
| [`firefox`](firefox/README.md) | Browser chrome + new tab | pywalfox consumer only (no matugen template); autoconfig JS adds the toolbar toggle and domain-only URL |

"Both flows" = the file is regenerated by either the wallpaper pipeline or the
fixed-palette pipeline; see [Theming](#theming).

¹ `foot/foot.ini` loads its palette with
`include=/home/rascal/.myenv/theme/palette/current/foot/theme.ini`, so it follows the
active theme the same way `kitty/kitty.conf` does. Flow A writes
`generated/matugen/wallpaper-based/foot/theme.ini`, Flow B
`generated/matugen/kanagawa-dragon-lotus/foot/theme.ini`; foot sees whichever one the
active theme exposes. Foot has no reload signal, but `palette.sh` sends OSC
10/11/4 to every running `foot`/`footclient` pty; without a running window, the
new colors appear in the next one.

² `yazi/theme.toml` is static on purpose and small (~40 lines: border symbol,
tab separators, `which` columns, notify/cmp icons) — the 43 KB icon table now
lives in the ignored `yazi/theme.toml.bak`. The generated files are the color
flavor and the preview tmTheme, both reachable inside the same flavor directory:
`~/.config/yazi/flavors/matugen.yazi/flavor.toml` and
`.../tmtheme.xml` → `~/.myenv/theme/palette/current/yazi/`.

³ `hermes` perlu symlink sekali:
`ln -sfn ~/.myenv/theme/palette/current/hermes/constellia.yml ~/.hermes/skins/constellia.yaml`,
lalu aktifkan dengan `hermes skin use constellia`. `constellia` hanya men-touch
symlink saat reload; gateway me-repaint bila skin aktifnya `constellia`.

---

## Shell selection (constellia)

[`constellia/`](constellia) answers one question per compositor — atlanta,
Noctalia, or `none` for a bare WM — then routes launcher, notifications, bar,
screenshot, session, idle, nightlight, wallpaper, volume, mic, brightness, OSD,
theme and feel to that shell. It is a router too: no daemon, and no state beyond
which shell is recorded for each WM.

```bash
constellia shell status              # recorded shell for hypr and niri
constellia shell select              # rofi card, then switch to the choice
constellia shell switch noctalia     # stop atlanta, start noctalia, record it
constellia shell switch none         # stop both, record none (bare WM)
constellia shell start|stop          # act on the recorded shell
constellia notifications toggle      # routed to the recorded shell
constellia doctor                    # backend paths and the session
```

State lives in `~/.local/state/constellia/shell/<wm>`: one line, `atlanta`,
`noctalia` or `none`, and a missing file means atlanta. `switch` checks and
hands over `org.freedesktop.Notifications` before writing state, and a failed
switch restores the shell it started from. `shell start` refuses to start a
second stack while the other shell is alive. With `none`, `shell start` starts
nothing and every shell capability exits `3`; `theme` and `feel` keep working.

Autostart in both compositors calls `constellia shell start`
(`hypr/config/core/autostart.lua`, `niri/conf/core/autostart.kdl`), so a new
session starts exactly one shell. Install the CLI and its fish completion with:

```bash
constellia/install.sh
```

`constellia --help` lists every capability; `constellia/README.md` has the full
matrix and the per-shell exceptions (for example `osd brightness` is
atlanta-only).

---

## Synchronizer

All repo↔`~/.config` plumbing goes through
[`.synchronizer/.sync.sh`](.synchronizer/.sync.sh) (pure bash). It **moves** the
real config into the repo and leaves a symlink behind — it never copies.

### Interactive

```bash
bash ~/.dotfile/.synchronizer/.sync.sh
```

Asks for the password (`atmin123`, hardcoded, 3 attempts), then shows a menu:

```text
1. Start linkings    # move configs into the repo and symlink them back
2. Restore links     # undo: move configs back to their original location
3. Status            # dry-run report; changes nothing
4. Clear
0. Exit
```

Options 1–3 then ask:

```text
Target (kosong = semua):
```

Leave it empty for **all** tools, or type one or more names separated by spaces
(`cava foot hypr`).

### Non-interactive

```bash
~/.dotfile/.synchronizer/.sync.sh <command> [tool ...]
```

| Command | Example | Effect |
|---|---|---|
| `link` | `sync.sh link` | link every tool |
| `link` | `sync.sh link cava` | link one tool |
| `link` | `sync.sh link cava foot` | link several tools |
| `restore` | `sync.sh restore hypr` | move a tool back to its origin |
| `status` | `sync.sh status` | report every tool |
| `status` | `sync.sh status cava` | report one tool |

The CLI path skips the password prompt.

Error messages (verified by running them):

| Situation | stderr | Exit |
|---|---|---|
| unknown command | `[ERR] Unknown command: <cmd> (use: link\|restore\|status [tool ...])` | `1` |
| unknown tool | `[ERR] unknown tool: <name> (not in tools.list)` | `0` — the remaining tools are still processed |
| config missing / cannot be moved | `[ERR] <tool>: <reason>` (e.g. `source not found`) | `0` |

### Status states

| State | Meaning |
|---|---|
| `LINKED` | target is a symlink pointing into `~/.dotfile` — all good |
| `STAGED (not linked)` | config is already in the repo, symlink not in place yet |
| `NOT LINKED` | still the original config in `~/.config` |
| `MISSING` | not found in the repo or in `~/.config` |

### State file

`.synchronizer/state.tmp` records `tool<TAB>original path` for each linked tool,
so `restore` can put a config back even when it does not live under `~/.config`.
It is local, machine-specific, and git-ignored (`**.tmp`).

### `tools.list` format

Blank lines and whole-line `#` comments are ignored — a trailing `# ...` is kept
as part of the path, so comments must sit on their own line. One tool per line:

```text
# name          → auto-locate under $XDG_CONFIG_HOME (default ~/.config)
kitty
hypr

# name:path     → use an explicit path (may be outside XDG, ~ allowed)
lazygit:~/.config/lazygit
```

Every current entry uses the explicit form; the `name`-only form above still
works and is resolved under `$XDG_CONFIG_HOME`.

---

## Theming

Source of truth: [`matugen/`](matugen) (symlinked as `~/.config/matugen`). The
engine is `matugen/matugen-ctl` — `palette <source>` (Flow A/B), `feel <profile>`,
`list`; it renders into the store and stops. Flipping `current` and reloading
consumers is `constellia theme palette` / `constellia feel`.

```text
        ┌─ wallpaper ─┐
color ──┤              ├─ matugen-ctl ─► template ─► ~/.myenv/theme/palette/generated/matugen/<palette>/
        └─ blueprint ──┘                                     │
                                                              ▼
                                        constellia flip ─► ~/.myenv/theme/palette/current  ◄─ symlink
                                                              │
                                          kitty, foot, alacritty, waybar, wlogout,
                                          swaync, rofi, eww, nvim, yazi, hermes, hypr, …
```

`~/.myenv` is the theme store **outside** this repo; the repo only renders into
it. Colours and feel are stored side by side and switched independently:

```text
~/.myenv/theme/palette/generated/<engine>/<palette>/   ← colours, one folder per engine
~/.myenv/theme/palette/current                         ← symlink, flipped by constellia
~/.myenv/theme/feel/generated/<profile>/      ← look & feel
~/.myenv/theme/feel/current                   ← symlink, flipped by constellia
```

Store layout lama yang datar (`palette/generated/<palette>`) tidak dibaca lagi;
pindahkan ke `palette/generated/matugen/<palette>` atau render ulang.

`matugen-ctl palette <source>` renders into `generated/matugen/<palette>` and
validates; `constellia theme palette` then flips the palette `current`.
`matugen-ctl feel <profile>` renders into `generated/<profile>`; `constellia
feel` flips the feel `current`. Nama engine, nama palet, dan profil feel
diturunkan dari symlink `current`.
Varian (dark/light) tidak bisa diturunkan dari path, jadi `constellia theme
palette` menyimpannya di `~/.local/state/constellia/theme`; `constellia theme
status [--json]` melaporkan keduanya saat diminta. `current-status.json` adalah
state lama untuk switcher: tidak ditulis lagi, dan `current` tetap jadi acuan.
Tidak ada switcher yang jalan: `script/theme.bak/` menyimpan stub lama,
on-click waybar yang memanggilnya masih mati, dan binding `Mod+T` sudah dihapus.

### Flow A — wallpaper-derived (Material You)

```bash
constellia theme palette <wallpaper>
```

- Config: `matugen/core/palette/wallpaper-based/config.<mode>.toml` (satu per mode)
- Templates: `matugen/core/palette/wallpaper-based/template/<mode>/*` untuk
  sebelas yang berubah warna antar mode, `…/template/*` untuk lima yang netral
- Vocabulary: `{{ colors.<role>.<scheme>.<format> }}` (MD3 roles: `primary`,
  `surface`, `on_surface`, …)
- Output: `~/.myenv/theme/palette/generated/matugen/wallpaper-based/<tool>/…`
- Config writes **relative** paths (`/kitty/theme.conf`); `matugen-ctl palette` owns the
  `-p ~/.myenv/theme/palette/generated/matugen/<palette>` prefix, and
  `constellia theme palette` owns the `current` flip

### Flow B — fixed palette (a named theme)

```bash
constellia theme apply kanagawa-dragon-lotus --mode dark
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json --target terminal
```

- `theme apply` juga menjalankan `matugen-ctl porter <nama>` dan memilih custom
  palette + mode di Noctalia lewat IPC; `theme palette` hanya merender/flip/reload.
- Target render: `constellia theme palette --list-targets`, `--target <grup|nama>`
  (bisa diulang). Tanpa `--target`, seluruh template dirender.
- Palette: `matugen/core/palette/kanagawa-dragon-lotus/blueprint/<variant>.json`
  — hand-authored, **one file per variant**, named after the variant only
  (`dark.json`, `light.json`). The theme name comes from the directory and
  `meta.name`, so a theme always resolves to `<theme>/blueprint/<variant>.json`.
- Templates: `matugen/core/palette/kanagawa-dragon-lotus/template/*`
- Vocabulary: the JSON is exposed at the template root, so templates read
  `{{ accent.primary }}`, `{{ syntax.keyword }}`, … — never `colors.*`
- Output: `~/.myenv/theme/palette/generated/matugen/kanagawa-dragon-lotus/<tool>/…`
- Full key-by-key reference: [`blueprint/README.md`](matugen/core/palette/kanagawa-dragon-lotus/blueprint/README.md)

> Color templates live in `matugen/core/palette/` — one directory per
> palette source (`wallpaper-based/`, `kanagawa-dragon-lotus/`). The **feel**
> flow is the directory `matugen/core/feel/`: profiles in
> `profiles/<profil>/{apps,hypr,niri}.json`, templates in `template/apps/` and
> `template/hypr/`, rendered by `config.apps.toml` + `config.hypr.toml`
> (see [`matugen/README.md`](matugen/README.md)).
>
> Keep the two flows in **separate config files**. Templates from Flow B fail
> under `matugen image` (no `accent.*`), and Flow A's `colors.*` does not exist
> under `matugen json`.

### Engine palet Noctalia

[`noctalia/`](noctalia) merender templatenya sendiri dari token map Noctalia dan
menulis `theme/palette/generated/noctalia/wallpaper-based/`; `constellia` yang
membalik symlink `current`.

```bash
constellia theme palette --engine noctalia <wallpaper>   # render + flip + reload
constellia theme palette --engine noctalia --from-shell  # palet GUI Noctalia
noctalia-ctl palette --dry-run <wallpaper>               # engine saja, tanpa flip
```

Ganti tema lewat GUI juga mengalir ke store yang sama: `sync.toml` mendaftarkan
user template yang men-dump palet aktif ke `~/.cache/noctalia/palette.json`, lalu
hook-nya memanggil `constellia theme sync-noctalia`. Bila palet aktif adalah
`custom <nama>` dengan blueprint Matugen untuk mode aktif, aplikasi eksternal
dirender oleh Matugen; untuk wallpaper/community/builtin/custom lain, dispatcher
memanggil fallback `constellia theme palette --from-shell --engine noctalia`.
Penerapan tema bernama dilakukan lewat
`constellia theme apply <nama> --mode dark` (Porter + Matugen + IPC Noctalia).

Layout store dan validasi dijelaskan di
[`noctalia/README.md`](noctalia/README.md); flip dan reload di
[`constellia/README.md`](constellia/README.md); aturan template di
[`noctalia/docs/NOCTALIA_SKILLS.md`](noctalia/docs/NOCTALIA_SKILLS.md).

### Warna `ls` (fish + bash)

`ls` tidak ikut dirender. `shell/ls-colors` adalah tabel statis yang hanya
memakai slot ANSI (`0`/`1`, `30`–`37`, `90`–`97`), tanpa truecolor dan tanpa
background. Karena itu warnanya otomatis mengikuti palette terminal yang aktif:
ganti wallpaper, warna `ls` ikut tanpa render ulang dan tanpa gate kontras.

- Fish: `~/.config/fish/theme/init.fish` (dari `shell/fish/init.fish`)
  mengekspor `LS_COLORS`; satu-satunya hook di config fish adalah
  `~/.config/fish/conf.d/50-shell-theme.fish` yang ditulis
  `shell/fish/install.sh`.
- Bash: `~/.bashrc` (dari `shell/bash/bashrc`) membaca tabel yang sama, dengan
  fallback `dircolors -b`.

Detail dan cara menambah tipe file: [`shell/README.md`](shell/README.md).

### Rasa per tema (look & feel)

Warna saja tidak membuat dua tema terasa berbeda. Rasa (`shape`: radius, border,
gap, sudut gradien; `surface`: opacity, dim; `material`: blur, bayangan;
`motion`: kecepatan, kurva, gaya animasi; `chrome`: blur layer, font, groupbar)
adalah data terpisah dari palet dan hidup di profil rasa per WM, dirender ke
`~/.myenv/theme/feel/current/hypr/feel.lua`. `chrome.rofi_radius` di blueprint
tetap dipakai rofi, tapi dibaca langsung oleh `source.rasi`, bukan lewat modul
Hyprland.

- **Rasa** — ubah `matugen/core/feel/profiles/<profil>/hypr.json`; referensi key
  ada di
  [`blueprint/README.md`](matugen/core/palette/kanagawa-dragon-lotus/blueprint/README.md).
- **Warna** — Flow A dan Flow B hanya menulis warna palet; angka rasa tidak ada
  di templat palet, jadi render palet lama tidak bisa menimpa feel.

Sisi Hyprland ikut terpisah: `hypr/config/appearance/palette.lua` memuat warna
dan `hypr/config/appearance/feel.lua` memuat rasa (default, clamp rentang aman,
validasi style animasi). `appearance/look.lua` dan `appearance/motion.lua`
merender keduanya ke payload `hl.config` / `hl.curve` / `hl.animation`, sedangkan
`hypr/hyprland.lua` hanya meng-orchestrate. Nama + varian tema tidak ikut ke
berkas tema Hyprland: identitas palet adalah engine + nama direktori di
`theme/palette/generated/`. Varian tema dilaporkan oleh `constellia theme
status` (state di `~/.local/state/constellia/theme`), bukan oleh berkas tema.

### Who reads the generated files

| Consumer | Reads |
|---|---|
| `kitty/kitty.conf` | `~/.myenv/theme/palette/current/kitty/theme.conf` |
| `alacritty/alacritty.toml` | `~/.myenv/theme/palette/current/alacritty/theme.toml` + `~/.myenv/theme/feel/current/alacritty/feel.toml` |
| `waybar/style.css`, `wlogout/style.css`, `swaync/style.css` | `~/.myenv/theme/palette/current/css/theme.css` |
| `rofi/themes/shared/theme.rasi` (shared by all Rofi layouts) | `~/.myenv/theme/palette/current/rasi/theme.rasi` + `~/.myenv/theme/feel/current/rasi/feel.rasi` |
| `eww/eww.scss` | `~/.myenv/theme/palette/current/scss/theme` |
| `nvim/lua/core/theme.lua` | `~/.myenv/theme/palette/current/nvim/theme.lua` |
| `foot/foot.ini` | `~/.myenv/theme/palette/current/foot/theme.ini` |
| `yazi/flavors/matugen.yazi/flavor.toml` | `~/.myenv/theme/palette/current/yazi/flavor.toml` (symlink) |
| `yazi/flavors/matugen.yazi/tmtheme.xml` | `~/.myenv/theme/palette/current/yazi/tmtheme.xml` (symlink) |
| `hypr/config/appearance/palette.lua` + `feel.lua` | `~/.myenv/theme/palette/current/hypr/theme.lua` (warna) + `~/.myenv/theme/feel/current/hypr/feel.lua` (rasa) |
| `~/.hermes/skins/constellia.yaml` (symlink) | `~/.myenv/theme/palette/current/hermes/constellia.yml` |

`swaync/style.css` is GTK 4 but reaches the palette exactly like waybar and
wlogout do, because GTK 4 does support `@import` (verified with GTK 4.22 +
swaync 0.12.6): the file holds one import line and then only derived colors and
metrics, no palette literals. Neither flow has a `post_hook` any more: after a
flip, `constellia` runs `swaync-client -rs` (only when swaync is running) so the
notification center repaints too (`-R` alone reloads
`config.json` only and leaves the stylesheet alone).

`nvim/lua/core/theme.lua` maps the generated palette onto TokyoNight keys and
owns every plugin highlight group; when the generated file is missing it falls
back to plain TokyoNight and warns. See
[`matugen/docs/NVIM_MAPPING.md`](matugen/docs/NVIM_MAPPING.md).

---

## Documentation

| Document | Contents |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Rules and repo map for AI agents |
| [`matugen/README.md`](matugen/README.md) | Matugen entry point, flows, and docs index |
| [`matugen/docs/MATUGEN_SKILLS.md`](matugen/docs/MATUGEN_SKILLS.md) | How to write, register and test matugen templates |
| [`matugen/docs/CHEATSHEETS.md`](matugen/docs/CHEATSHEETS.md) | MD3 role vocabulary and semantic mapping |
| [`matugen/docs/VOCABULARY.md`](matugen/docs/VOCABULARY.md) | Sample `matugen --show-colors` output and how to read it |
| [`matugen/docs/NVIM_MAPPING.md`](matugen/docs/NVIM_MAPPING.md) | Which palette key colors which part of Neovim |
| [`matugen/docs/WM_FEEL_MATRIX.md`](matugen/docs/WM_FEEL_MATRIX.md) | Per-feature feel matrix: Hyprland vs niri, app fallbacks, include gotchas |
| [`constellia/README.md`](constellia/README.md) | Theme flipper (`--engine`, flip, reload), shell routing per WM, switch/rollback contract, `doctor` |
| [`constellia/KEYBIND_DECISIONS.md`](constellia/KEYBIND_DECISIONS.md) | Behaviour decisions for the #13 keybinding migration |
| [`atlanta/README.md`](atlanta/README.md) | Desktop CLI: verbs, providers, bar selection, idle/nightlight |
| [`atlanta/DEPENDENCIES.md`](atlanta/DEPENDENCIES.md) | Provider binaries and the install checklist |
| [`rofi/README.md`](rofi/README.md) | `rofi-ctl`: launcher layouts, wallpaper gallery, shell picker |
| [`waybar/README.md`](waybar/README.md) | `waybar-ctl`: per-session config, process control, status |
| [`hypr/docs/ROADMAP_V57.md`](hypr/docs/ROADMAP_V57.md) | Hyprland 0.57 migration and the unimplemented-feature backlog |
| [`eww/README.md`](eww/README.md) | Indeks Eww: peta konfigurasi dan daftar dokumen |
| [`eww/docs/bar/README.md`](eww/docs/bar/README.md) | Manual bar Eww: `eww-ctl bar island`, setelan, adapter, troubleshooting |
| [`eww/docs/depth-clock/README.md`](eww/docs/depth-clock/README.md) | Jam wallpaper berlapis: kendali, layout, dan masker foreground |
| [`eww/docs/depth-clock/GUIDE.md`](eww/docs/depth-clock/GUIDE.md) | Langkah konkret membuat depth clock untuk wallpaper baru |
| [`eww/docs/depth-clock/MASK_TUNING.md`](eww/docs/depth-clock/MASK_TUNING.md) | Keputusan engine mask, biaya terukur, dan resep menyunting `final.png` |
| [`…/blueprint/README.md`](matugen/core/palette/kanagawa-dragon-lotus/blueprint/README.md) | Every key of the fixed-palette JSON |
| [`noctalia/README.md`](noctalia/README.md) | Noctalia palette engine: `noctalia-ctl palette`, sources, store layout |
| [`noctalia/docs/NOCTALIA_SKILLS.md`](noctalia/docs/NOCTALIA_SKILLS.md) | writing/testing Noctalia templates + verified engine limits |

---

## Setup on a new machine

```bash
git clone <repo-url> ~/.dotfile
bash ~/.dotfile/.synchronizer/.sync.sh link
bash ~/.dotfile/constellia/install.sh
```

`constellia/install.sh` links `constellia` into `~/.local/bin` and installs the
fish completion; autostart in both WMs calls that path. Then make the theme
available, since generated files are not committed:

```bash
# wallpaper theme
constellia theme palette <wallpaper>

# or the fixed palette
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json
```

Requires `matugen` (4.x) on `PATH` and the store's `current` symlinks
(`~/.myenv/theme/palette/current`, `~/.myenv/theme/feel/current`) pointing at
rendered directories.
