return {
  "folke/twilight.nvim",
  cmd = "Twilight",
  opts = function()
    local colors = require("appearance").colors

    return {
      dimming = {
        alpha = 0.2,
        color = { "Normal" },
        term_bg = colors.bg_dark,
      },
      context = 20,
      treesitter = true,
    }
  end,
}
