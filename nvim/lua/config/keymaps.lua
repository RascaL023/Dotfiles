local close = require("features.close")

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
map("v", "<leader>y", '"+y', { desc = "Clipboard: copy selection" })
map({ "n", "v" }, "<leader>p", '"+p', { desc = "Clipboard: paste" })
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
map("n", "<leader>=", "<C-w>+", { desc = "Window: resize taller" })
map("n", "<leader>-", "<C-w>-", { desc = "Window: resize shorter" })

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

map({ "n", "i" }, "<C-a>", function()
  vim.cmd("normal! ggVG")
end, { desc = "Selection: select all" })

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
  require("features.aichat").ask()
end, { desc = "AI: ask about selection" })
map("n", "<leader>at", function()
  require("features.aichat").toggle()
end, { desc = "AI: toggle terminal" })

map("n", "gd", vim.lsp.buf.definition, { desc = "LSP: go to definition" })
map("n", "gD", vim.lsp.buf.declaration, { desc = "LSP: go to declaration" })
map("n", "<leader>lt", "<cmd>LspToggleBuffer<CR>", { desc = "LSP: toggle buffer" })
map("n", "<leader>lT", "<cmd>LspToggleFiletype<CR>", { desc = "LSP: toggle filetype" })

map(
  "n",
  "<leader>uh",
  "<cmd>nohlsearch<CR><Esc>",
  { silent = true, desc = "UI: clear search highlight" }
)
map("n", "<leader>uw", toggle_wrap, { desc = "UI: toggle wrap" })

map("n", "<leader>?", function()
  require("features.cheatsheet").show()
end, { desc = "Help: open keymap cheatsheet" })

map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal: leave terminal mode" })
