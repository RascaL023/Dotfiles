return {
  {
    "karb94/neoscroll.nvim",
    config = function()
      require("neoscroll").setup()
    end,
  },
  {
    "ziontee113/color-picker.nvim",
    config = function()
      require("color-picker")
      vim.keymap.set("n", "<leader>uc", "<cmd>PickColor<CR>", { desc = "UI: pick color" })
    end,
  },
  {
    "norcalli/nvim-colorizer.lua",
    config = function()
      require("colorizer").setup({
        "*"; -- highlight semua file
      }, {
        RGB = true,
        RRGGBB = true,
        names = true,
        tailwind = true,
        css = true,
      })
    end
  }
}

