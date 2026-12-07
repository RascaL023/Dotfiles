vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")
require("config.filetypes")
require("config.ui")
require("config.keymaps")
require("core.theme_watch").start()
require("core.lazy")
require("core.livereload")

vim.g.VM_maps = {
  ["Find Under"] = "<C-d>",
  ["Find Subword Under"] = "<C-d>",
}
