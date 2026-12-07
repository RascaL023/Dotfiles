return {
  "norcalli/nvim-colorizer.lua",
  event = "VeryLazy",
  config = function()
    require("colorizer").setup({ "*" }, {
      RGB = true,
      RRGGBB = true,
      names = true,
      tailwind = true,
      css = true,
    })
  end,
}
