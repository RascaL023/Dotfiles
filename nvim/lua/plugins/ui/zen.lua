return {
  "folke/zen-mode.nvim",
  cmd = "ZenMode",
  keys = {
    {
      "<leader>tz",
      function()
        require("zen-mode").toggle()
      end,
      desc = "UI: toggle zen mode",
    },
  },
  opts = {
    window = {
      width = 0.7,
      height = 0.8,
      backdrop = 0,
      options = {
        signcolumn = "no",
        number = false,
        relativenumber = false,
        cursorcolumn = false,
        foldcolumn = "0",
        winhighlight = "Normal:ZenNormal",
      },
    },
    plugins = {
      options = {
        enabled = true,
        ruler = false,
        showcmd = false,
        laststatus = 0,
      },
      twilight = { enabled = true },
      gitsigns = { enabled = false },
    },
    on_open = function()
      vim.cmd("PencilSoft")
      vim.b.miniindentscope_disable = true
    end,
    on_close = function()
      vim.cmd("PencilOff")
      vim.b.miniindentscope_disable = false
    end,
  },
}
