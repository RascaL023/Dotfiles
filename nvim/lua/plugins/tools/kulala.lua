return {
  "mistweaverco/kulala.nvim",
  version = "v5.3.4",
  ft = { "http", "rest" },
  cmd = { "Kulala" },
  keys = {
    {
      "<leader>kr",
      function()
        require("kulala").run()
      end,
      desc = "Kulala: run request",
    },
  },
  config = function()
    require("kulala").setup({
      env_file = ".env",
      split_direction = "vertical",
      formatters = {
        json = { "jq" },
      },
    })
  end,
}
