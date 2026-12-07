local close = require("features.close")

require("features.lsp_toggle").setup()

local map = vim.keymap.set

local function toggle_wrap()
  local enabled = not vim.wo.wrap

  vim.wo.wrap = enabled
  vim.wo.linebreak = enabled
  vim.wo.breakindent = enabled
end

map("n", "<Space>", "<Nop>", { desc = "Editor: disable space" })

map({ "n", "v" }, "<C-s>", "<cmd>write<CR>", { desc = "File: save" })
map("i", "<C-s>", "<Esc>:w<CR>i", { desc = "File: save" })
map("n", "<leader>w", close.window, { desc = "Window: close" })
map("n", "<leader>q", close.buffer, { desc = "Buffer: close" })

map("n", "<C-h>", "<C-w>h", { desc = "Window: focus left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window: focus down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window: focus up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window: focus right" })
map("n", "<A-Left>", "<C-w>h", { desc = "Window: focus left" })
map("n", "<A-Down>", "<C-w>j", { desc = "Window: focus down" })
map("n", "<A-Up>", "<C-w>k", { desc = "Window: focus up" })
map("n", "<A-Right>", "<C-w>l", { desc = "Window: focus right" })
map("n", "<C-Left>", "<C-w><", { desc = "Window: resize left" })
map("n", "<C-Right>", "<C-w>>", { desc = "Window: resize right" })

map("n", "<A-k>", ":m .-2<CR>==", { desc = "Line: move up" })
map("n", "<A-j>", ":m .+1<CR>==", { desc = "Line: move down" })
map("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Line: move up" })
map("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Line: move down" })
map("i", "<A-k>", "<Esc>:m .-2<CR>==gi", { desc = "Line: move up" })
map("i", "<A-j>", "<Esc>:m .+1<CR>==gi", { desc = "Line: move down" })

map("n", "]b", "<cmd>bnext<CR>", { desc = "Buffer: next" })
map("n", "[b", "<cmd>bprevious<CR>", { desc = "Buffer: previous" })
map("v", "<Tab>", ">gv", { desc = "Indent: increase" })
map("v", "<S-Tab>", "<gv", { desc = "Indent: decrease" })

map("i", "<S-Left>", "<Esc>gh<Left>", { desc = "Selection: extend left" })
map("i", "<S-Right>", "<Esc>gh<Right>", { desc = "Selection: extend right" })
map("i", "<S-Up>", "<Esc>gh<Up>", { desc = "Selection: extend up" })
map("i", "<S-Down>", "<Esc>gh<Down>", { desc = "Selection: extend down" })
map("v", "<S-Left>", "<Left>", { desc = "Selection: extend left" })
map("v", "<S-Right>", "<Right>", { desc = "Selection: extend right" })
map("v", "<S-Up>", "<Up>", { desc = "Selection: extend up" })
map("v", "<S-Down>", "<Down>", { desc = "Selection: extend down" })
map({ "n", "i" }, "<S-End>", "<Esc>v<End>", { desc = "Selection: extend to end" })
map({ "n", "i" }, "<S-Home>", "<Esc>v<Home>", { desc = "Selection: extend to home" })
map({ "n", "i" }, "<C-a>", function()
  vim.cmd("normal! ggVG")
end, { desc = "Selection: select all" })

map("i", "<C-BS>", "<C-w>", { desc = "Edit: delete word before" })
map("i", "<C-H>", "<C-w>", { desc = "Edit: delete word before" })
map("i", "<C-Del>", "<C-o>dw", { desc = "Edit: delete word after" })

map({ "n", "i" }, "<C-/>", function()
  require("Comment.api").toggle.linewise.current()
end, { desc = "Comment: toggle line" })
map(
  "v",
  "<C-/>",
  "<Esc><cmd>lua require('Comment.api').toggle.linewise(vim.fn.visualmode())<CR>i",
  { desc = "Comment: toggle selection" }
)

map("n", "<leader>ff", function()
  require("telescope.builtin").find_files({ no_ignore = false })
end, { desc = "Telescope: find files" })
map("n", "<leader>fF", function()
  require("telescope.builtin").find_files({ no_ignore = true, hidden = true })
end, { desc = "Telescope: find files including ignored" })
map("n", "<leader>fg", "<cmd>Telescope live_grep<CR>", { desc = "Telescope: live grep" })
map("n", "<leader>fb", "<cmd>Telescope buffers<CR>", { desc = "Telescope: buffers" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<CR>", { desc = "Telescope: help tags" })
map("n", "<leader>fd", "<cmd>Telescope diagnostics<CR>", { desc = "Telescope: diagnostics" })
map(
  "n",
  "<leader>fs",
  "<cmd>Telescope lsp_document_symbols<CR>",
  { desc = "Telescope: document symbols" }
)
map(
  "n",
  "<leader>fS",
  "<cmd>Telescope lsp_workspace_symbols<CR>",
  { desc = "Telescope: workspace symbols" }
)
map("n", "<leader>fc", "<cmd>Telescope colorscheme<CR>", { desc = "Telescope: colorschemes" })
map("n", "<leader>fr", "<cmd>Telescope resume<CR>", { desc = "Telescope: resume" })
map("n", "<leader>fk", function()
  require("telescope.builtin").keymaps({ modes = { "n", "v", "i", "x" } })
end, { desc = "Telescope: all keymaps" })

map("n", "<leader>gg", function()
  require("snacks").lazygit()
end, { desc = "Git: open lazygit" })
map("n", "<leader>gs", "<cmd>Telescope git_status<CR>", { desc = "Git: status" })
map("n", "<leader>gf", "<cmd>Telescope git_files<CR>", { desc = "Git: tracked files" })

map("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", { desc = "Tree: toggle" })
map("n", "<leader>E", function()
  local path = vim.fn.input("Open tree at: ", vim.fn.getcwd() .. "/")

  if path ~= "" then
    require("nvim-tree.api").tree.open({ path = path })
  end
end, { desc = "Tree: open at path" })
map("n", "<leader>gi", function()
  require("nvim-tree.api").tree.toggle_gitignore_filter()
end, { desc = "Tree: toggle gitignore filter" })

map("n", "<leader>tt", function()
  local dir = vim.fn.input("Tab folder: ", "", "dir")

  if dir == "" then
    return
  end

  vim.cmd("tabnew")
  vim.cmd.tcd(dir)
  require("telescope.builtin").find_files()
end, { desc = "Tab: new at folder" })

map("v", "<leader>aa", function()
  require("core.aichat").ask()
end, { desc = "AI: ask about selection" })
map("n", "<leader>at", function()
  require("core.aichat").toggle()
end, { desc = "AI: toggle terminal" })

map("n", "gd", vim.lsp.buf.definition, { desc = "LSP: go to definition" })
map("n", "gD", vim.lsp.buf.declaration, { desc = "LSP: go to declaration" })
map("n", "<leader>lt", "<cmd>LspToggleBuffer<CR>", { desc = "LSP: toggle buffer" })
map("n", "<leader>lT", "<cmd>LspToggleFiletype<CR>", { desc = "LSP: toggle filetype" })

map("n", "<leader>uh", "<cmd>nohlsearch<CR><Esc>", { silent = true, desc = "UI: clear search highlight" })
map("n", "<leader>uw", toggle_wrap, { desc = "UI: toggle wrap" })
map("n", "<leader>tz", function()
  require("zen-mode").toggle()
end, { desc = "UI: toggle zen mode" })

map("n", "<leader>mm", "<cmd>Markview toggle<CR>", { desc = "Markdown: toggle preview" })
map("n", "<leader>?", function()
  require("core.cheatsheet").show()
end, { desc = "Help: open keymap cheatsheet" })

map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal: leave terminal mode" })
