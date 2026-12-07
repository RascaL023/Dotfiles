return {
  "folke/flash.nvim",
  event = "VeryLazy",
  ---@type Flash.Config
  opts = {
    labels = "asdfghjklqwertyuiopzxcvbnm",
    search = {
      incremental = true,
    },
    jump = {
      jumplist = true,
      pos = "start",
    },
    label = {
      uppercase = false,
    },
  },
  keys = {
    {
      "<leader>s",
      mode = { "n", "x", "o" },
      function()
        require("flash").jump()
      end,
      desc = "Flash: jump",
    },
    {
      "<leader>S",
      mode = { "n", "x", "o" },
      function()
        require("flash").treesitter()
      end,
      desc = "Flash: treesitter",
    },
    {
      "<c-s>",
      mode = "c",
      function()
        require("flash").toggle()
      end,
      desc = "Flash: toggle search",
    },
  },
}
