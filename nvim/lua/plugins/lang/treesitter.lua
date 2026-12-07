return {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile" },

    config = function()
      require("nvim-treesitter.configs").setup({
        -- A language without a parser loses every nvim-treesitter module
        -- (highlight, indent, incremental selection) and falls back to the
        -- regex engine, so keep this list complete.
        ensure_installed = {
          "lua",
          "java",
          "javascript",
          "typescript",
          "html",
          "css",
          "json",
          "rust",
          "sql",
          "bash",
          "yaml",
          "go", "gomod", "gosum", "gowork",
          "svelte",
          "markdown",
          "markdown_inline",
          "yuck",
        },

        highlight = { enable = true },
        indent = {
          enable = true,
          -- HTML pakai HtmlIndent() bawaan Vim agar konsisten 2 spasi (treesitter buggy di html)
          disable = { "html" },
        },

        incremental_selection = {
          enable = true,
          keymaps = {
            init_selection = "<C-Space>",
            node_incremental = "<C-Space>",
            node_decremental = "<C-BS>",
          },
        },
      })
    end,
  }
