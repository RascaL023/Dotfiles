# Shell colours

`shell/` holds one static `LS_COLORS` table and the two loaders that export it.
Nothing here is rendered, and nothing here reads the palette store: the table
uses ANSI slots (`0`/`1`, `30`–`37`, `90`–`97`), so `ls` already follows the
palette the terminal is painted with.

## Structure

```text
~/.dotfile/shell/
├── README.md
├── ls-colors                 # the table, one key=value per line
├── bash/
│   └── bashrc               -> ~/.bashrc
└── fish/
    ├── init.fish             # exports LS_COLORS
    └── install.sh            # theme link + conf.d hook for fish
```

`tools.list` registers both sides:

```text
shell/fish:~/.config/fish/theme
shell/bash/bashrc:~/.bashrc
```

Fish does not read nested directories by itself, so `shell/fish` is synced to
`~/.config/fish/theme` and one small `~/.config/fish/conf.d/50-shell-theme.fish`
shim sources `init.fish`. Bash uses the synced `~/.bashrc`.

## The table

```text
shell/ls-colors             # fish: ~/.config/fish/theme/ls-colors
                            # bash: resolved from ~/.bashrc's own directory
```

- **ANSI slots only.** No `38;5;N`, no `38;2;r;g;b`, no background
  (`40`–`47`, `100`–`107`, `48`). Bright slots (`90`–`97`) are used so a file
  type keeps its contrast on both dark and light palettes.
- **Not rendered.** Changing the wallpaper re-colours `ls` with no render, no
  extra store file and no contrast gate, because the terminal palette is the
  only source of the actual RGB values.
- **One line per entry.** Blank lines and `#` comments are skipped by both
  loaders, so the file can stay grouped and explained.
- To add a type, add one line; keep the value inside the allowed slots.
- Guard test: `python3 -m unittest discover -s ~/.dotfile/shell/tests` rejects
a truecolor value, a background slot or a duplicate key.

## Installing

On a new machine, install the fish hook **before** syncing so
`~/.config/fish/theme` exists as a source path:

```bash
~/.dotfile/shell/fish/install.sh
~/.dotfile/.synchronizer/.sync.sh link shell/fish shell/bash/bashrc
```

`install.sh` creates `~/.config/fish/theme -> ~/.dotfile/shell/fish` when the
link is absent (and repairs a dangling one), then writes the single
`conf.d/50-shell-theme.fish` shim. It never touches the rest of the fish
config. Bash needs no installer: `~/.bashrc` is the synced file.

## Behaviour

- Fish reads the table at startup and exports `LS_COLORS`; open a new shell to
  pick up an edit (`source ~/.config/fish/theme/init.fish` in a running one).
- Bash reads it at startup after any `dircolors` call, so the table wins; the
  `dircolors -b` fallback only runs when the file is unreadable.
- Neither shell sets a background, and neither depends on a palette render, so
  the colours survive a failed or skipped theme change.
