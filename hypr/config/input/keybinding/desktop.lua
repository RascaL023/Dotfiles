-- Desktop shell surfaces owned by other tools: bar toggles, notification
-- center, wallpaper picker, shell picker and the blue-light filter.

local kb  = require("config.input.keybinding.helpers")
local mod = kb.mod
local exec = kb.exec

local launcher = require("config.capability.launcher")

-- ---------------------------------------------------------------------- bar --
hl.bind(mod .. " + O",        kb.constellia("bar", "toggle"))
hl.bind(mod .. " + X",        kb.constellia("bar.panel", "toggle", "profile"))
hl.bind(mod .. " + D",        kb.constellia("bar.panel", "toggle", "distro"))
hl.bind(mod .. " + CTRL + X", exec("eww-ctl daemon restart"))

-- -------------------------------------------------------------------- shell ---
hl.bind(mod .. " + ALT + S",  kb.constellia("shell", "select"))

-- ------------------------------------------------------------ notifications --
hl.bind(mod .. " + N", kb.constellia("notifications", "toggle"))

-- -------------------------------------------------------------- wallpaper ---
-- `launcher.pick_wallpaper` arms a layer-animation override before launching.
hl.bind(mod .. " + W", function() launcher.pick_wallpaper() end)

-- --------------------------------------------------------------- blue light --
hl.bind(mod .. " + SHIFT + N", kb.constellia("nightlight", "toggle"))
