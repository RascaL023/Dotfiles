return {
  "echasnovski/mini.indentscope",
  version = false,
  event = "BufReadPost",
  opts = {
    symbol = "▎",
    options = { try_as_border = true },
    draw = {
      delay = 50,
      priority = 3,
    },
  },
  init = function()
    vim.api.nvim_create_autocmd("FileType", {
      pattern = { "alpha", "dashboard", "NvimTree", "telescope", "help" },
      callback = function()
        vim.b.miniindentscope_disable = true
      end,
    })
  end,
}
