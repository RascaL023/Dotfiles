return {
  "goolord/alpha-nvim",
  lazy = false,
  opts = function()
    return require("features.dashboard").opts("stone")
  end,
}
