return {
  "nvim-telescope/telescope.nvim",
  cmd = "Telescope",
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    {
      "<leader>ff",
      function()
        require("telescope.builtin").find_files({ no_ignore = false })
      end,
      desc = "Telescope: find files",
    },
    {
      "<leader>fF",
      function()
        require("telescope.builtin").find_files({ no_ignore = true, hidden = true })
      end,
      desc = "Telescope: find files including ignored",
    },
    {
      "<leader>fg",
      function()
        require("telescope.builtin").live_grep()
      end,
      desc = "Telescope: live grep",
    },
    {
      "<leader>fb",
      function()
        require("telescope.builtin").buffers()
      end,
      desc = "Telescope: buffers",
    },
    {
      "<leader>fh",
      function()
        require("telescope.builtin").help_tags()
      end,
      desc = "Telescope: help tags",
    },
    {
      "<leader>fd",
      function()
        require("telescope.builtin").diagnostics()
      end,
      desc = "Telescope: diagnostics",
    },
    {
      "<leader>fs",
      function()
        require("telescope.builtin").lsp_document_symbols()
      end,
      desc = "Telescope: document symbols",
    },
    {
      "<leader>fS",
      function()
        require("telescope.builtin").lsp_workspace_symbols()
      end,
      desc = "Telescope: workspace symbols",
    },
    {
      "<leader>fc",
      function()
        require("telescope.builtin").colorscheme()
      end,
      desc = "Telescope: colorschemes",
    },
    {
      "<leader>fr",
      function()
        require("telescope.builtin").resume()
      end,
      desc = "Telescope: resume",
    },
    {
      "<leader>fk",
      function()
        require("telescope.builtin").keymaps({ modes = { "n", "v", "i", "x" } })
      end,
      desc = "Telescope: all keymaps",
    },
    {
      "<leader>gs",
      function()
        require("telescope.builtin").git_status()
      end,
      desc = "Git: status",
    },
    {
      "<leader>gf",
      function()
        require("telescope.builtin").git_files()
      end,
      desc = "Git: tracked files",
    },
  },
  config = function()
    require("telescope").setup({
      defaults = {
        layout_strategy = "flex",
        file_ignore_patterns = { "%.git/" },
        path_display = function(_, path)
          local parts = vim.split(path, "/", { trimempty = true })
          local count = #parts

          if count > 4 then
            return "../" .. table.concat(parts, "/", count - 3, count)
          end

          return path
        end,
        sorting_strategy = "ascending",
        layout_config = {
          prompt_position = "top",
        },
        winblend = 10,
        borderchars = { "━", "┃", "━", "┃", "┏", "┓", "┛", "┗" },
      },
      pickers = {
        find_files = {
          no_ignore = false,
          hidden = true,
        },
      },
    })
  end,
}
