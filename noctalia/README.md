# Noctalia

Palette generation for [Noctalia](https://noctalia.dev) 5.x: derive a token map
from a wallpaper (or take an existing one) and render the templates in
`core/palette/wallpaper-based/`. This is an **engine**: it writes the store and
stops. `constellia theme palette --engine noctalia` flips `current` and reloads
the consumers.

The `noctalia-ctl` entry point covers the palette workflow only; the shell's own
`config.toml` in this folder is not rendered by it.

## Usage

```bash
# Apply lewat flipper (render + flip + reload)
constellia theme palette --engine noctalia ~/Pictures/wall.png
constellia theme palette --engine noctalia --from-shell

# Engine saja (render ke generated/, tanpa flip/reload)
noctalia-ctl palette ~/Pictures/wall.png
noctalia-ctl palette ~/.config/noctalia/palettes/solarized.json
noctalia-ctl palette --from-shell
```

| Option | Effect |
|---|---|
| `-n`, `--dry-run` | print the commands, change nothing |
| `-s`, `--scheme <name>` | wallpaper generator (default: `[theme].wallpaper_scheme`, else `m3-tonal-spot`) |
| `-m`, `--mode <light\|dark>` | render config and default mode (default: the mode Noctalia reports) |
| `--schemes` | print the valid scheme names, one per line |
| `-b`, `--pure-black` | force the OLED surface ramp |
| `--from-shell` | render the palette Noctalia currently resolved (GUI sync) |
| `-h`, `--help` | usage |

## Install

```bash
~/.dotfile/noctalia/install.sh --dry-run   # lihat rencana, tidak mengubah apa pun
~/.dotfile/noctalia/install.sh             # pasang symlink, aman diulang
~/.dotfile/noctalia/install.sh --remove    # cabut, hanya symlink milik checkout ini
```

Installer hanya mengurus `noctalia-ctl` dan membuat dua symlink:
`~/.local/bin/noctalia-ctl` dan `~/.config/fish/completions/noctalia-ctl.fish`.
Tidak ada render, store, atau `config.toml` yang disentuh. Ia idempoten, menolak
menimpa berkas biasa atau symlink milik pihak lain (exit `1`), dan menerima
`BIN_DIR` / `FISH_COMPLETION_DIR` untuk mengarahkan tujuan saat menguji.

Palette sources:

- an image (`png`, `jpg`, `jpeg`, `webp`, `gif`, `bmp`) becomes
  `noctalia theme <image> --both -o palette.json`
- an existing token map (`.json`): a community palette from
  `~/.local/state/noctalia/community-palettes/`, a file in `palettes/`, or a
  previous dump

## Store

```text
~/.myenv/theme/palette/generated/noctalia/wallpaper-based/   rendered files
~/.myenv/theme/palette/current -> generated/noctalia/wallpaper-based
```

Each producer owns its engine folder — `generated/matugen/` for matugen,
`generated/noctalia/` here — so both can ship a `wallpaper-based` palette and
`current` still names the engine that is live.

A render is staged in `generated/noctalia/.wallpaper-based.tmp`, validated
(non-empty files, no leftover `{{ }}` or `<* *>`), then moved into place. The
engine never flips `current`; `constellia` does it only after the engine exits
`0`. `THEME_ROOT` overrides the store.

`--scheme` names come from `noctalia-ctl palette --schemes`. Without `--mode`
the mode is read from `noctalia msg theme-mode-get`, then `[theme].mode`, then
`dark`; an explicit `--mode` selects `config.<mode>.toml` and
`--default-mode` directly.

Noctalia has no `-p <store>` flag and resolves `output_path` against the render
config's directory, so the config is copied into the staging directory.

Reload lives in the flipper, `constellia/lib/reload.sh`: consumers read
`current`, so they do not care which palette produced it. That includes `wal`
(pywalfox): the render writes `wal/colors.json` into the store; constellia
symlinks it to `~/.cache/wal/colors.json` and runs `pywalfox update`. Hermes
consumes the same store through `current/hermes/constellia.yml` (linked once at
`~/.hermes/skins/constellia.yaml`); constellia touches that link, so the running
gateway repaints when `constellia` is the active skin.

## Sinkron dengan GUI

Perubahan tema di Settings → Theme ikut masuk ke store yang sama. `sync.toml`
mendaftarkan user template `palette-dump`: Noctalia merender
`core/palette/palette-dump.json` (token map dark + light) ke
`${XDG_CACHE_HOME:-~/.cache}/noctalia/palette.json`, lalu `post_hook`-nya
menjalankan `constellia theme sync-noctalia` (dispatcher source-aware).

Dispatcher membaca source + nama palette aktif lewat `noctalia msg
color-scheme-get` dan mode lewat `noctalia msg theme-mode-get`, tanpa mengubah
palette Noctalia itu sendiri:

- `custom <nama>` yang punya `matugen/core/palette/<nama>/blueprint/<mode>.json`
  → aplikasi eksternal dirender **matugen**; shell Noctalia tetap memakai
  custom palette hasil `matugen-ctl porter <nama>`.
- `wallpaper`, `community`, `builtin`, atau `custom` tanpa blueprint yang cocok
  → fallback `constellia theme palette --from-shell --engine noctalia`, jalur
  yang sama dengan render manual.

`--from-shell` membaca mode aktif lewat `noctalia msg theme-mode-get`, dengan
fallback `[theme].mode` di `settings.toml` → `config.toml` → `dark`. Token map
itu dirender ke `generated/noctalia/wallpaper-based/` dan divalidasi; constellia
membalik `current` dan me-reload consumer. Lock bersama mencegah hook yang
terpicu saat `theme apply` meminput state transisi; sinkronisasi berulang
bersifat idempoten. Untuk memicu ulang tanpa mengganti tema: `noctalia msg
templates-apply`.

## Layout

```text
noctalia-ctl                       entry point (`palette …`)
script/palette.sh                  palette workflow
sync.toml                          user template + hook for GUI palette sync
core/palette/palette-dump.json     dumps the resolved palette (dark + light)
core/palette/wallpaper-based/
  config.dark.toml                 one [templates.*] per consumer, dark mode
  config.light.toml                the same list for light mode
  template/                        mode-neutral templates (niri, hypr, herdr, yazi)
  template/dark/                   templates that read colors.<role>.dark
  template/light/                  templates that read colors.<role>.light
docs/NOCTALIA_SKILLS.md            template syntax, engine limits, testing
```

Colour templates are split per mode, because the engine cannot branch on the
mode: `lighten`/`darken` move a colour in one direction regardless of the
background, so one shared file is always wrong in one of the two modes (a
negative shift that dims a dark palette turns a light one nearly black). Each
file names its mode explicitly (`colors.error.dark.hex`), which also makes the
render independent of `--default-mode`.

Template authoring rules and verified engine limits live in
[`docs/NOCTALIA_SKILLS.md`](docs/NOCTALIA_SKILLS.md).
