return {
  "OXY2DEV/markview.nvim",
  ft = "markdown",
  keys = {
    { "<leader>mm", "<cmd>Markview toggle<CR>", desc = "Markdown: toggle preview" },
  },
  opts = {
    highlight_groups = "dynamic",
    preview = { enable = false },
    filetypes = { "markdown" },
  },
}
