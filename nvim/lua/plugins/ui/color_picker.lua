return {
  "ziontee113/color-picker.nvim",
  keys = {
    { "<leader>uc", "<cmd>PickColor<CR>", desc = "UI: pick color" },
  },
  config = function()
    require("color-picker")
  end,
}
