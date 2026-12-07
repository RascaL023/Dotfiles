return {
  "nvim-lualine/lualine.nvim",
  event = "UIEnter",
  config = function()
    local icons = require("appearance").icons

    require("lualine").setup({
      options = {
        theme = "tokyonight",
        section_separators = {
          left = icons.lualine_left,
          right = icons.lualine_right,
        },
        component_separators = "|",
      },
    })
  end,
}
