return {
  "neovim/nvim-lspconfig",
  dependencies = { "mfussenegger/nvim-jdtls" },
  config = function()
    require("lsp").setup()
  end,
}
