return {
  "nvim-lualine/lualine.nvim",
  event = "UIEnter",
  config = function()
    local icons = require("appearance").icons

    require("lualine").setup({
      options = {
        -- Lualine has no bundled "tokyonight" theme, so a string here falls
        -- back to "auto" and ignores the generated palette.
        theme = require("appearance.statusline").theme,
        section_separators = {
          left = icons.lualine_left,
          right = icons.lualine_right,
        },
        component_separators = "|",
      },
    })
  end,
}
