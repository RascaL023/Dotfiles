# Neovim

Neovim 0.11 config, symlinked from `~/.config/nvim`. Startup target: at or under
150 ms with the plugin set lazy-loaded.

## Structure

```text
nvim/
├── init.lua                 # ordered requires only
├── lua/
│   ├── config/              # startup: options, filetypes, ui, keymaps, lazy
│   ├── appearance/          # palette, tokyonight mapping, plugin groups, lualine theme, icons, watcher
│   ├── lsp/                 # capabilities, server registry, toggle, java
│   ├── features/            # aichat, cheatsheet, close, spring_reload, dashboard
│   └── plugins/             # lazy specs, one plugin per file
│       ├── edit/            # autopairs, cmp, comment, multi_cursor
│       ├── find/            # flash, telescope
│       ├── git/             # gitsigns
│       ├── lang/            # emmet, lsp, markdown, mason, treesitter
│       ├── tools/           # kulala, undotree
│       └── ui/              # alpha, colors, lualine, tree, scroll, zen
├── after/lsp/               # per-server settings merged by vim.lsp.config
├── ftplugin/                # html, java, json, jsonc
└── stylua.toml
```

`plugins/init.lua` imports every domain, because `{ import = "plugins" }` only
reads top-level files and `<dir>/init.lua`.

## Keymaps

Editor-wide maps live in `lua/config/keymaps.lua`; plugin maps live in their spec
`keys` and load the plugin on first use. Descriptions are English and follow
`<Group>: <action>`. `<leader>?` lists them.

| Group | Keys |
|---|---|
| Find | `<leader>f{f,F,g,b,h,d,s,S,c,r,k}` |
| Git | `<leader>g{g,s,f}`, `<leader>h*` hunks, `]h`/`[h` |
| LSP | `gd`, `gD`, `<leader>l{t,T}`, native `gr*` and `K` |
| Explorer | `<leader>e`, `<leader>E`, `<leader>gi` |
| AI | `<leader>aa` (selection), `<leader>at` |
| Markdown | `<leader>mm` |
| Flash | `<leader>s`, `<leader>S` |
| Toggle/tab | `<leader>t{z,t}`, `<leader>u{h,w,c,t}` |
| Close | `<leader>w` window, `<leader>q` buffer, `<C-s>` save |

`<Tab>`/`<S-Tab>` keep their native meaning; buffer cycling is `]b`/`[b`.
Treesitter selection is `<C-Space>`/`<C-BS>`.

## LSP

`lua/lsp/servers.lua` describes every server once, `lua/lsp/init.lua` registers
them and enables the whole list, and `after/lsp/<server>.lua` adds only the
settings that apply. `tsserver` is `ts_ls`; jdtls is started by
`ftplugin/java.lua` through `lua/lsp/java.lua` with a per-project workspace.

`<leader>lt` detaches the buffer, `<leader>lT` disables the filetype through
`vim.lsp.enable(name, false)` and re-enables it by firing `FileType`.

## Appearance

`~/.myenv/theme/palette/current/nvim/theme.lua` (rendered by matugen, outside
this repo) is loaded eagerly by `lua/appearance/init.lua`. When it is missing or
incomplete the module stays in fallback and the colorscheme falls back to plain
tokyonight night. `appearance/watch.lua` re-arms on the `current` symlink and
calls `reload()` on writes.

`appearance/statusline.lua` builds the lualine theme from that palette and
`appearance/theme.lua` overrides `StatusLine`/`StatusLineNC`, because TokyoNight
paints inactive statusline text with `fg_gutter` (a gutter surface). Keep those
two in sync with `palette.lua` rather than returning a theme name string, which
would make lualine fall back to `auto`.

## Verification

```bash
nvim --headless -u nvim/init.lua +qa                     # loads clean
nvim --headless +qa --startuptime /tmp/nvim-start.log    # startup time
stylua nvim/                                             # format
```
