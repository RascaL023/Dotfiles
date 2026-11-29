-- Media keys: sink/source volume and backlight. Volume, mic and brightness
-- feedback is constellia's OSD, which maps onto whichever shell owns it.

local kb = require("config.input.keybinding.helpers")

-- -------------------------------------------------------------------- audio --
hl.bind("XF86AudioRaiseVolume",  kb.constellia("volume", "up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  kb.constellia("volume", "down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",         kb.constellia("volume", "mute"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      kb.constellia("mic", "toggle"),  { locked = true, repeating = true })

-- ---------------------------------------------------------------- backlight --
hl.bind("XF86MonBrightnessUp",   kb.constellia("brightness", "up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", kb.constellia("brightness", "down"), { locked = true, repeating = true })
