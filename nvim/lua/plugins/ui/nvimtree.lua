return {
  "nvim-tree/nvim-tree.lua",
  cmd = "NvimTreeToggle",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  keys = {
    { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Tree: toggle" },
    {
      "<leader>E",
      function()
        local path = vim.fn.input("Open tree at: ", vim.fn.getcwd() .. "/")

        if path ~= "" then
          require("nvim-tree.api").tree.open({ path = path })
        end
      end,
      desc = "Tree: open at path",
    },
    {
      "<leader>gi",
      function()
        require("nvim-tree.api").tree.toggle_gitignore_filter()
      end,
      desc = "Tree: toggle gitignore filter",
    },
  },
  config = function()
    require("nvim-tree").setup({
      git = {
        ignore = false,
        show_on_dirs = true,
        show_on_open_dirs = true,
      },
    })
  end,
}
