vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")
require("config.filetypes")
require("config.ui")
require("config.keymaps")
require("appearance").setup()
require("appearance.watch").start()
require("config.lazy")
require("features.spring_reload").setup()
