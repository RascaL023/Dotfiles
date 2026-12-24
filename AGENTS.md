# AGENTS.md

**Purpose:** keep config sync and theming in this repo mistake-free. Two jobs
live here: (1) moving configs between `~/.dotfile` and `~/.config` via
`.synchronizer/.sync.sh`, and (2) painting tools from one color source via
`matugen/`.

Nothing here is Hyprland-specific. The repo ships a `hypr/` config, but the sync
script and the theming pipeline work with any compositor.

---

## Ground rules (read first)

- **Edit configs only inside `~/.dotfile`.** `~/.config/<tool>` is a symlink to
  the same file — editing "the copy" edits the repo.
- **Do not run `.synchronizer/.sync.sh`** unless the user asks. `link`/`restore`
  **move** real configs on disk.
- **Do not commit or push** unless the user asks.
- **Branch for structural changes.** Routine edits land on `dev`; a change that
  moves files or touches several consumers goes on `feature/<area>/<name>`
  (e.g. `feature/matugen/feel-structure`), is committed there, then merged back.
- **Never hand-edit generated artifacts.** Change the template or palette, then
  re-render:

  | Artifact | Produced by | Ignored? |
  |---|---|---|
  | `~/.myenv/theme/palette/generated/**` | `matugen-ctl palette` (outside the repo) | n/a |
  | `~/.myenv/theme/feel/generated/**` | `matugen-ctl feel` (outside the repo) | n/a |

- **`.private/`** directories (e.g. `matugen/.private/`) are git-ignored scratch
  and session notes — never a source of truth.
- **`*.bak`, `*.tmp`** files are git-ignored; do not rely on them as data.

---

## Where things live

```text
~/.dotfile
├── .synchronizer/{.sync.sh,state.tmp}
├── tools.list                    # tools the synchronizer manages
├── matugen/
│   ├── matugen-ctl               # entry point: palette | feel | list (render only)
│   ├── script/
│   │   ├── palette.sh            # render palette → generated/matugen/<palette>
│   │   └── feel.sh               # render a feel profile → generated/<profile>
│   ├── core/feel/                        #   numbers/booleans, per WM
│   │   ├── config.apps.toml              #   shared apps/font config
│   │   ├── config.hypr.toml              #   Hyprland config
│   │   ├── config.niri.toml              #   niri config
│   │   ├── profiles/<profile>/{apps,hypr,niri}.json
│   │   └── template/{apps,hypr,niri}/    #   per-consumer templates
│   ├── core/palette/                     # color templates, one dir per source
│   │   ├── wallpaper-based/
│   │   │   ├── config.dark.toml          #   Flow A render config, dark
│   │   │   ├── config.light.toml         #   Flow A render config, light
│   │   │   ├── template/dark/*           #   Flow A templates, dark only
│   │   │   ├── template/light/*          #   Flow A templates, light only
│   │   │   └── template/*                #   Flow A templates, mode-neutral
│   │   └── kanagawa-dragon-lotus/
│   │       ├── blueprint/*.json          #   Flow B palette (one per variant)
│   │       ├── template/*                #   Flow B templates
│   │       ├── config.toml               #   Flow B render config
│   │       └── blueprint/README.md       #   key-by-key reference
│   ├── README.md                 # entry point, flows, and docs index
│   └── docs/                     # theming docs
├── noctalia/
│   ├── noctalia-ctl              # entry point: `palette …` (render only)
│   ├── script/palette.sh         # render → generated/noctalia/wallpaper-based
│   ├── sync.toml                 # user template + hook: source-aware dispatcher
│   ├── core/palette/{palette-dump.json,wallpaper-based/}
│   └── README.md                 # usage + store layout
├── nvim/ kitty/ foot/ …          # one directory per tool, symlinked to ~/.config
└── README.md                     # user-facing overview
```

Entry points:

- Config sync: `.synchronizer/.sync.sh`
- Theming flipper: `constellia theme palette` / `constellia theme apply` /
  `constellia theme sync-noctalia` / `constellia feel` — renders, flips
  `current`, then reloads consumers
- Engines (render only): `matugen/matugen-ctl` (`palette`, `feel`, `list`; no
  flip, no reload) and `noctalia/noctalia-ctl palette`; configs in
  `matugen/core/{palette,feel}/`, usage in `noctalia/README.md`
- Agent docs: this file + `matugen/docs/` + `noctalia/docs/`

---

## Commands

### Sync — `.synchronizer/.sync.sh` (pure bash)

```bash
# interactive (asks password "atmin123", 3 tries, then a menu)
bash ~/.dotfile/.synchronizer/.sync.sh

# non-interactive (no password prompt)
~/.dotfile/.synchronizer/.sync.sh link    [tool ...]
~/.dotfile/.synchronizer/.sync.sh restore [tool ...]
~/.dotfile/.synchronizer/.sync.sh status  [tool ...]
```

- `link` — move the config into the repo, then symlink it back into place
- `restore` — undo: move the config from the repo back to its original path
- `status` — dry-run report, changes nothing
- Omit the tool argument to act on **all** tools from `tools.list`

### Theming — matugen 4.x

```bash
# Apply: render, flip current, reload consumers
constellia theme palette <wallpaper>
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json
constellia theme palette --engine noctalia --from-shell
constellia theme palette ~/.dotfile/matugen/core/palette/kanagawa-dragon-lotus/blueprint/dark.json --target terminal
constellia theme apply kanagawa-dragon-lotus --mode dark
constellia theme sync-noctalia
constellia feel default

# Reload consumers without rendering
constellia theme palette

# Engine only: render into generated/, never flip
~/.dotfile/matugen/matugen-ctl palette --dry-run <wallpaper>
~/.dotfile/noctalia/noctalia-ctl palette --dry-run <palette>.json
```

`--engine matugen|noctalia` picks the renderer and defaults to `matugen`; the
recorded shell never decides it. `matugen-ctl palette` always passes `--source-color-index 0` on `matugen image`. If you
call matugen directly, pass it yourself (or `--prefer …`), or matugen may open
an interactive color picker and hang.

Test a template into `/tmp` before rendering over a live path — recipe in
`matugen/docs/MATUGEN_SKILLS.md`, section 0.

### Palette Noctalia (engine kedua)

```bash
# Apply through the flipper
constellia theme palette --engine noctalia <wallpaper>
constellia theme palette --engine noctalia --from-shell

# Engine only (render, no flip, no reload)
~/.dotfile/noctalia/noctalia-ctl palette <wallpaper>
~/.dotfile/noctalia/noctalia-ctl palette <palette>.json
```

Tidak ada subcommand lain: seluruh workflow palette berada di `palette`. Store
dan validasi dijelaskan di `noctalia/README.md`; flip dan reload milik
`constellia`.

---

## Theming: two flows, keep them apart

| | Flow A — wallpaper | Flow B — fixed palette |
|---|---|---|
| Config | `matugen/core/palette/wallpaper-based/config.<mode>.toml` | `matugen/core/palette/<theme>/config.toml` |
| Palette source | the image | `blueprint/<variant>.json` (hand-written) |
| Command | `constellia theme palette <wallpaper>` | `constellia theme palette <blueprint>.json` |
| Template vocabulary | `{{ colors.<role>.<scheme>.<format> }}` | root-level keys: `{{ accent.primary }}`, `{{ syntax.keyword }}` |
| Themes here | `wallpaper-based` | `kanagawa-dragon-lotus` |
| Output | `~/.myenv/theme/palette/generated/matugen/wallpaper-based/<tool>/…` | `~/.myenv/theme/palette/generated/matugen/<theme>/<tool>/…` |

Rules:

- **Separate config per flow.** Adding a Flow B template to `matugen/core/palette/wallpaper-based/config.<mode>.toml`
  breaks every `matugen image` run (no `accent.*` in a Material You palette).
- **Flow A is per mode.** One config per mode (`config.dark.toml`, `config.light.toml`),
  picked by `matugen/script/palette.sh`. Eleven templates live in `template/dark/`
  and `template/light/` with the mode written into every token; five shared ones
  (`herdr`, `yazi`, `yazi-tmtheme`, `hypr`, `niri`) stay in `template/` on
  `.default`, so they still follow `--mode`. A mode-sensitive edit belongs in
  both copies, a shared edit in neither.
- **Hermes skin is one consumer across all engines and flows.** Each render
  writes `hermes/constellia.yml`; `~/.hermes/skins/constellia.yaml` is a symlink
  to `~/.myenv/theme/palette/current/hermes/constellia.yml` (Hermes only loads
  `<name>.yaml`), created once during setup — `reload.sh` only touches it.
  The Hermes gateway watches the active skin's mtime, so a touch repaints when
  `constellia` is active and is a no-op otherwise; `my-palette.yaml` is left
  untouched. Activate once with `hermes skin use constellia`.
- **`output_path` is relative** in both palette configs (`/kitty/theme.conf`),
  exactly like the feel configs: `matugen/script/palette.sh` supplies
  `-p ~/.myenv/theme/palette/generated/matugen/<palette>` and validates the
  result; `constellia theme palette` then flips `palette/current`. Rendering one
  of these configs with bare `matugen` writes to `/kitty/theme.conf` at the
  filesystem root.
- **Feel is its own flow, not part of a palette.** Colors write
  `~/.myenv/theme/palette/current`, feel writes `~/.myenv/theme/feel/current`; no file is
  written by both. A profile is a directory of per-owner data:
  `matugen/core/feel/profiles/<profile>/apps.json` (WM-independent apps),
  `hypr.json` (Hyprland only) and `niri.json` (niri only, rendered to
  `niri/feel.kdl`). `matugen-ctl feel` detects the active WM and renders only
  that part plus `apps.json`; adding a profile never touches the templates or
  `config.apps.toml` / `config.hypr.toml` / `config.niri.toml`.
- **Render feel through `constellia feel <profile>`** (engine:
  `matugen/script/feel.sh`). The engine renders into
  `~/.myenv/theme/feel/generated/<profile>`, then constellia flips
  `theme/feel/current`, so a failed render never leaves the desktop on a
  half-written profile. Matugen
  cannot resolve a missing/empty key (no `default` filter, no conditionals), so
  a profile must carry every key the templates read, and empty-value semantics
  belong to the consumer or to `matugen/script/feel.sh` — never to the template.
- **One blueprint file = one variant, and the file name is the variant:**
  `blueprint/dark.json`, `blueprint/light.json`. The path is therefore always
  `<theme>/blueprint/<variant>.json`, which is what a theme switcher composes;
  the theme identity lives in the directory name and `meta.name` inside the
  JSON, never in the file name. The two files are independent — nothing syncs
  them automatically.
- **Noctalia is a separate producer, not a third flow.** It renders its own
  config in `noctalia/core/palette/wallpaper-based/` into
  `generated/noctalia/wallpaper-based/`; `constellia` flips the same
  `palette/current`. Never add its templates to a matugen config. Each producer
  owns its engine folder (`generated/matugen/`, `generated/noctalia/`), so both
  can ship a `wallpaper-based` palette without colliding, and `current` names the
  engine that is live. A theme change in Noctalia's GUI dumps the resolved
  palette to `~/.cache/noctalia/palette.json`, then `sync.toml`'s `post_hook`
  runs `constellia theme sync-noctalia`: a `custom` palette whose name matches a
  Matugen blueprint for the active mode routes external apps to Matugen; all
  other sources keep the existing `--from-shell --engine noctalia` fallback.
  The dispatcher never changes Noctalia's active palette, and a shared
  non-blocking lock stops a hook fired during `theme apply` from rendering an
  intermediate state.
- **Source-aware ownership:** for a Matugen named theme, Matugen owns external
  apps, Porter translates its blueprint into Noctalia's custom palette,
  Noctalia colours its own shell, and Constellia orchestrates IPC, publication
  and reload. `constellia theme apply <theme> --mode dark` runs Porter, Matugen,
  IPC (`color-scheme-set custom <theme>`, `theme-mode-set <mode>`), then flips
  `current`. Noctalia being stopped does not block rendering/publication. A
  failed Matugen render never falls back to Noctalia for a named theme.
- **`--target` selects rendering, not reload.** Groups (`terminal`, `syntax`,
  `desktop`, `compositor`, `tools`, `gtk`) and individual template names come
  from `constellia theme palette --list-targets`; consumer arguments and
  `-N|--no-reload` remain separate. Without `--target`, full-render behaviour
  is unchanged. Partial renders merge into a complete output of the same
  engine/palette/variant/source hash (sidecar manifest
  `generated/.meta/<engine>/<name>.meta`), preserving unselected files; a
  missing or mismatched baseline is rejected instead of activating an
  incomplete or mixed theme. Flow B's `gtk` target emits colour-only
  `@define-color` declarations separate from the font-only feel GTK templates.
- **Placeholder names are not shared** between flows — the same tool needs its
  own template per flow. Never assume a value exists; grep the template.
- `~/.myenv` is the theme store **outside** this repo: this repo only renders
  into it. Two independent axes live side by side: `theme/palette/` (colours)
  and `theme/feel/` (look & feel), both flipped by `constellia` after the
  engine renders. Each has a `current` symlink to its
  active `generated/<engine>/<name>` directory, so switching is one symlink
  flip and
  never re-renders. There is **no working theme switcher**: the old one in
  `~/.myenv/script/` is parked in `theme.bak/`, its `theme-picker.sh` just execs
  `nextwall.sh`, and the waybar on-click still calls that missing path. `Mod+T`
  was removed from both WMs. The legacy engine's own `assets/templates/**` is
  not managed from here.

---

## Neovim theming

- `nvim/lua/appearance/` owns Neovim colors, one module per job:
  - `palette.lua` loads `~/.myenv/theme/palette/current/nvim/?.lua` →
    `require("theme")`, validates it (`check_palette`), and owns
    `FALLBACK_COLORS`, `blend()` and `build_colors()`.
  - `theme.lua` turns the built colors into TokyoNight options plus the base
    highlight and syntax overrides.
  - `plugin_highlights.lua` owns every highlight group the plugins do not
    define; it re-applies on `ColorScheme`.
  - `icons.lua` holds the glyph set, `watch.lua` waits for palette writes and
    calls `appearance.reload()`.
  - `init.lua` loads the palette eagerly and exposes `colors`, `icons`,
    `syntax`, `palettes`, `fallback`, `setup()` and `reload()`.
- If that `require` fails — or the palette loads but is incomplete — the module
  enters fallback mode: `fallback = true` and `colors` holds `FALLBACK_COLORS`
  (`fg`, `bg`, `bg_dark`, `bg_highlight`, `magenta`, identical to TokyoNight
  `style = "night"`). `colors` and `syntax` are **always** tables, so consumers
  such as `zen.lua` and `smear_cursor.lua` never index nil; every override
  returns early while `fallback` is set. Never assume the real palette loaded —
  check `fallback`. Fallback only covers keys read at startup (outside
  `on_highlights`/`build_colors`); add new ones to `FALLBACK_COLORS`.
- `reload()` always exists and validates with `pcall(build_colors, fresh)`
  before attaching, so a broken, empty or half-written `theme.lua` never changes
  what is on screen — and a palette that appears later moves Neovim out of
  fallback without a restart. `build_colors` starts with `check_palette`: every
  `extra.syntax` key it or `apply_syntax_highlights` reads must be a string and
  `colors` must hold 16 ANSI entries, so a palette with a silently missing key
  is rejected whole instead of installing empty highlight groups. `attach()`
  accepts the candidate colors already computed by that check and reuses them.
  `nvim/init.lua` loads `appearance` and starts `appearance.watch` **before**
  `config.lazy` so the watcher survives a failing plugin spec.
- Templates that produce it:
  - Flow A: `matugen/core/palette/wallpaper-based/template/nvim.lua` → `~/.myenv/theme/palette/generated/matugen/wallpaper-based/nvim/theme.lua`
  - Flow B: `matugen/core/palette/kanagawa-dragon-lotus/template/nvim.lua` → `~/.myenv/theme/palette/generated/matugen/kanagawa-dragon-lotus/nvim/theme.lua`
- **Both flows write into their own generated folder; activation is the
  `current` flip** that `constellia theme palette` performs after validation.
  The loader only ever reads `current/nvim/theme.lua`.
- **Both templates emit exactly the same key set** (verified: `background`,
  `foreground`, `cursor`, `colors[16]`, `extra.{accent,container,text,layer,
  border,status,fg,bg,syntax,ui}`; Flow B just omits `source`). So one mapping
  logic serves both — document new keys in `matugen/docs/NVIM_MAPPING.md`.
- Keep **data** (generated palette) separate from **mapping**
  (`appearance/palette.lua` → `appearance/theme.lua`): the template engine cannot
  do color arithmetic; `blend()` and every derived shade belong in
  `appearance/palette.lua`.

---

## Shell colours

- `shell/ls-colors` is a **static** table (`key=value` per line, ANSI slots only:
  `0`/`1`, `30`–`37`, `90`–`97`). No `38;5`, no `38;2`, no background, no render
  step: `ls` follows the terminal palette the palette render already set, so a
  theme change never regenerates it and never fails a gate over it.
- Loaders: `shell/fish/init.fish` (synced to `~/.config/fish/theme`, sourced by
  the single `conf.d/50-shell-theme.fish` shim that `shell/fish/install.sh`
  writes) and `shell/bash/bashrc` (synced to `~/.bashrc`, resolves the table
  from its own path, falls back to `dircolors -b`). Both skip blank and `#`
  lines, so the table can stay commented.
- Never write literal RGB values there: a fixed colour goes stale on the next
  wallpaper, and the palette's ANSI slots are what keep the file types readable.
  Bright slots (`90`–`97`) carry the file types; `90` is the dim slot for noise
  (logs, backups, `mh`).

---

## State & metadata

- **Sync state:** `.synchronizer/state.tmp`, tab-separated `tool<TAB>original path`.
  Local, machine-specific, git-ignored. This is what makes `restore` exact.
- **`tools.list`** — one tool per line:
  - `tool` → auto-locate a file/dir/symlink under the config root
  - `tool:explicit_path` → explicit source path (e.g. `lazygit:~/.config/lazygit`)
  - blank lines and `#` comments are ignored
- **Theme status:** `~/.myenv/theme/current-status.json` is legacy machine state
  for the parked switcher (`~/.myenv/script/theme.bak/`); nothing in this repo
  writes or reads it. The authoritative palette and feel are the directories
  `theme/palette/current` and `theme/feel/current` resolve to, and
  `constellia theme status [--json]` derives engine, palette, variant and feel
  from those links plus `~/.local/state/constellia/theme`. `theme/path.txt` was
  removed in the store migration.

---

## Signals & gotchas

- Each `link` / `restore` **moves** the real config — it is not a copy.
- Existing targets inside the repo are backed up with a `.bak-<timestamp>` suffix.
- Unknown tool → `[ERR] unknown tool: <name> (not in tools.list)`; a config that
  cannot be found or linked → `[ERR]` with the reason.
- Status words: `LINKED`, `STAGED (not linked)`, `NOT LINKED`, `MISSING`.
- The interactive menu accepts one or more space-separated tools; empty = all.
- The password prompt exists **only** in interactive mode.
- **Neovim: one missing tree-sitter parser disables everything for that
  language.** nvim-treesitter gates *all* its modules on
  `parsers.has_parser(lang)` (`configs.lua` → `is_enabled`), so a language that
  is absent from `ensure_installed` in `nvim/lua/plugins/treesitter.lua`
  silently loses highlighting, treesitter indent, and the
  incremental-selection `<CR>` mapping — falling back to regex
  `syntax/<lang>.vim` plus `indent/<lang>.vim`. Check the parser before
  debugging selection, indent, or color for a single language.
- **cava's `theme` is a hard include.** cava exits when the file named by
  `[color] theme` is missing, so `cava/themes/current` must resolve to a rendered
  palette before launch. See `cava/README.md`.
- **GTK 4 has `@import`** (verified: GTK 4.22 + swaync 0.12.6 — the imported
  value reached the rendered pixel). `swaync/style.css` therefore carries **no**
  palette literals: it imports
  `/home/rascal/.myenv/theme/palette/current/css/theme.css`, the same file
  `waybar/style.css` and `wlogout/style.css` read. Add colors to the theme,
  never to that stylesheet.
- **`swaync-client -rs` reloads CSS; `-R` only reloads `config.json`.** Neither
  config has a `post_hook` now; `constellia` calls `-rs` after a flip, and only
  when swaync is actually running.
- **`post_hook` runs through `$SHELL` (fish here), not bash** — the only hook left
  is Noctalia's palette dump, and it calls `constellia` directly. Keep hooks
  shell-agnostic: `swaync-client -rs 2>/dev/null || true` is fine, `$?` is a
  fish syntax error and fails the whole hook.
- A missing named color in GTK 4 is **silent** — it falls back to the widget
  default instead of warning. Verify an import by rendering (probe rule +
  pixel), not by grepping logs.

---

## Documentation map

| Document | Read it for |
|---|---|
| `README.md` | user-facing overview: sync usage, tool table, theming summary |
| `matugen/README.md` | matugen entry point, flows, and docs index |
| `matugen/docs/MATUGEN_SKILLS.md` | writing/registering/testing matugen templates + verified engine gotchas |
| `matugen/docs/CHEATSHEETS.md` | Material You role vocabulary → UI job mapping |
| `matugen/docs/VOCABULARY.md` | sample `--show-colors` dump; how to read a role table |
| `matugen/docs/WM_FEEL_MATRIX.md` | per-feature feel matrix: Hyprland-only, niri-only, differing semantics, app-level fallbacks, niri include gotchas |
| `noctalia/README.md` | `noctalia-ctl palette` usage, palette sources, store layout |
| `noctalia/docs/NOCTALIA_SKILLS.md` | Noctalia agent skill: palette sources, token/formats/filters, render config, verified engine limits, testing recipe, repo wiring |
| `constellia/README.md` | theme flipper (`--engine`, flip, reload), shell selection per WM, capability matrix, switch/rollback contract, `doctor` |
| `constellia/KEYBIND_DECISIONS.md` | behaviour decisions for the #13 keybinding migration and what stays unbound |
| `atlanta/README.md` | desktop CLI: verbs, providers, bar selection, idle/nightlight |
| `rofi/README.md` | `rofi-ctl`: launcher layouts, wallpaper gallery, shell picker |
| `waybar/README.md` | `waybar-ctl`: per-session config, process control, status |
| `firefox/README.md` | Firefox chrome CSS, the pywalfox dependency, chrome symlink, autoconfig JS |
| `cava/README.md` | cava `[color] theme = 'current'`, its theme-store symlink, and SIGUSR1 reload |
| `shell/README.md` | static `LS_COLORS` table, fish/bash loaders, fish install |
| `matugen/docs/NVIM_MAPPING.md` | which palette key colors which Neovim highlight group |
| `matugen/core/palette/kanagawa-dragon-lotus/blueprint/README.md` | every key of the Flow B blueprint JSON |
| `hypr/docs/ROADMAP_V57.md` | Hyprland 0.57 migration (breaking changes), unimplemented features: recipes, verification steps, backlog |
| `eww/README.md` | Eww index: config map and document list |
| `eww/docs/bar/README.md` | the Eww bar: `eww-ctl bar island`, settings, adapter, troubleshooting |
| `eww/docs/depth-clock/README.md` | the wallpaper depth clock: `depth-ctl`, layout knobs, foreground mask |
| `eww/docs/depth-clock/GUIDE.md` | step-by-step build recipe for a new wallpaper |
| `eww/docs/depth-clock/MASK_TUNING.md` | mask decisions: engine/model choice, measured cost, alpha-editing recipe |

When behavior changes, update the document that states it — these files are
verified against the repo, so a stale line is a bug.

---

## Setup on a new machine

1. `git clone <repo-url> ~/.dotfile`
2. `bash ~/.dotfile/.synchronizer/.sync.sh link`
3. `bash ~/.dotfile/shell/fish/install.sh` — symlinks `~/.config/fish/theme`
   into the repo and writes the one `conf.d/50-shell-theme.fish` hook that loads
   `LS_COLORS`; without it fish has no `ls` colours.
4. `bash ~/.dotfile/constellia/install.sh` — symlinks `constellia` into
   `~/.local/bin` and installs the fish completion. Autostart in `hypr/` and
   `niri/` calls that path, so without this step a new session starts no shell.
5. Ensure `matugen` (4.x) is on `PATH`.
6. Render both axes so `~/.myenv/theme/palette/current` and
   `~/.myenv/theme/feel/current` exist:
   `constellia theme palette <source>` and `constellia feel default`.
7. If Hermes is installed, link its skin into the palette store once and
   activate it:
   `ln -sfn ~/.myenv/theme/palette/current/hermes/constellia.yml ~/.hermes/skins/constellia.yaml`
   and `hermes skin use constellia`.

--- 

## Testing

If you want to test on `/tmp`, use `/tmp/Dotfiles` directory.
Don't directly create file on `/tmp`.
It will better if you create another directory recursively by context.
For example: use `/tmp/Dotfiles/Noctalia` for testing noctalia feature.
