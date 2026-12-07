vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")
require("config.filetypes")
require("config.ui")
require("config.keymaps")
require("core.theme_watch").start()
require("config.lazy")
require("core.livereload")
