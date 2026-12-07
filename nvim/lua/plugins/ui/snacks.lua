return {
  "folke/snacks.nvim",
  priority = 900,
  lazy = false,
  keys = {
    {
      "<leader>gg",
      function()
        require("snacks").lazygit()
      end,
      desc = "Git: open lazygit",
    },
  },
  opts = function()
    return require("core.theme").snacks_opts()
  end,
}
