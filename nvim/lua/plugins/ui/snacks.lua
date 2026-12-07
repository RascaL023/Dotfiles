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
    return {
      notifier = {
        enabled = true,
        timeout = 3000,
        style = "fancy",
        width = { min = 36, max = 0.4 },
        margin = { top = 1, right = 1, bottom = 0 },
        padding = true,
        icons = {
          error = " ",
          warn = " ",
          info = " ",
          debug = " ",
          trace = " ",
        },
      },

      input = {
        enabled = true,
      },

      picker = {
        enabled = true,
        ui_select = true,
      },

      styles = {
        notification = {
          border = "rounded",
          backdrop = 60,
          wo = { winblend = 5 },
        },

        input = {
          border = "rounded",
          width = 52,
          row = 2,
        },
      },
    }
  end,
}
