return {
  "nvim-lualine/lualine.nvim",
  event = "UIEnter",
  config = function()
    local theme = require("core.theme")

    require("lualine").setup({
      options = {
        theme = "tokyonight",
        section_separators = {
          left = theme.icons.lualine_left,
          right = theme.icons.lualine_right,
        },
        component_separators = "|",
      },
    })
  end,
}
