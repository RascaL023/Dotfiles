-- Screen capture: screen/region/window screenshot and colour picking.

local kb  = require("config.input.keybinding.helpers")
local mod = kb.mod
local exec = kb.exec

hl.bind(mod .. " + S",         kb.constellia("screenshot", "screen"))
hl.bind(mod .. " + CTRL + S",  kb.constellia("screenshot", "region"))
hl.bind(mod .. " + SHIFT + S", kb.constellia("screenshot", "window"))
hl.bind(mod .. " + CTRL + P",  exec([[hyprpicker -a | wl-copy && notify-send "Color picked!" "$(wl-paste)"]]))
