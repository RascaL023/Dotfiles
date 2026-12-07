return {
  "numToStr/Comment.nvim",
  keys = {
    {
      "<C-/>",
      mode = { "n", "i" },
      function()
        require("Comment.api").toggle.linewise.current()
      end,
      desc = "Comment: toggle line",
    },
    {
      "<C-/>",
      mode = "v",
      "<Esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<CR>i",
      desc = "Comment: toggle selection",
    },
  },
  config = function()
    require("Comment").setup()
  end,
}
