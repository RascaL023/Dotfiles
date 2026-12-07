return {
  {
    "williamboman/mason.nvim",
    cmd = "Mason",
    config = function()
      require("mason").setup()
    end,
  },
  {
    "williamboman/mason-lspconfig.nvim",
    cmd = { "MasonInstall", "MasonUninstall", "MasonUpdate" },
    dependencies = { "neovim/nvim-lspconfig" },
    config = function()
      require("mason-lspconfig").setup({
        ensure_installed = {},
        automatic_enable = {
          exclude = { "jdtls" },
        },
      })
    end,
  },
}
