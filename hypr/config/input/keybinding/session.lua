-- Session lifecycle: lock the screen, open the logout dialog, toggle the idle
-- timers of the active shell. Scripts own the dialogs; these bindings only
-- trigger them.

local kb  = require("config.input.keybinding.helpers")
local mod = kb.mod

hl.bind(mod .. " + CTRL + L",  kb.constellia("session", "lock"))
hl.bind(mod .. " + ESCAPE",    kb.constellia("session", "menu"))
hl.bind(mod .. " + I",         kb.constellia("idle", "toggle"))
