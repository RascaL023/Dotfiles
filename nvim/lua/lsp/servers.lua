return {
  bashls = {},
  gopls = {},
  hyprls = {},

  clangd = {
    cmd = {
      "clangd",
      "--background-index",
      "--completion-style=detailed",
      "--header-insertion=never",
      "--query-driver=/nix/store/*/bin/*-elf-*,/home/rascal/.platformio/packages/**/bin/*-elf-*",
    },
    filetypes = { "c", "cpp", "objc", "objcpp" },
    root_markers = { ".clangd", "platformio.ini", "compile_commands.json", ".git" },
  },

  html = {
    filetypes = { "html", "htm" },
  },

  intelephense = {
    cmd = { "intelephense", "--stdio" },
    filetypes = { "php" },
    root_markers = { "composer.json", ".git" },
  },

  jsonls = {
    filetypes = { "json", "jsonc" },
  },

  lua_ls = {},

  nixd = {},

  postgres_lsp = {
    cmd = { "postgres-language-server", "lsp-proxy" },
    filetypes = { "sql" },
    root_markers = { "postgres-language-server.jsonc", ".git" },
  },

  rust_analyzer = {
    filetypes = { "rust" },
    root_markers = { "Cargo.toml", "rust-project.json", ".git" },
  },

  svelte = {
    cmd = { "svelteserver", "--stdio" },
    filetypes = { "svelte" },
  },

  ts_ls = {
    cmd = { "typescript-language-server", "--stdio" },
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
    root_markers = { "package.json", "tsconfig.json", "jsconfig.json", ".git" },
  },
}
