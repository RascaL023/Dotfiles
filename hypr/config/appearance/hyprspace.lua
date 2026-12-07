
-- Hyprspace overview appearance and behavior

local palette = require("config.appearance.palette")
local feel = require("config.appearance.feel")

hl.config({
    plugin = {
        overview = {
            -- ------------------------------------------------
            -- Appearance
            -- ------------------------------------------------
            panelColor = palette.material.shadow.color,
            panelBorderColor = palette.shape.border_active,

            workspaceActiveBackground = palette.shape.border_active2,
            workspaceInactiveBackground = palette.shape.border_inactive,

            workspaceActiveBorder = palette.shape.border_active,
            workspaceInactiveBorder = palette.shape.border_inactive,

            -- ------------------------------------------------
            -- Layout
            -- ------------------------------------------------
            panelHeight = 250,
            panelBorderWidth = feel.shape.border,
            workspaceMargin = 12,
            workspaceBorderSize = 1,

            centerAligned = true,

            -- Follow your existing Hyprland gaps
            gapsIn = feel.shape.gaps_in,
            gapsOut = feel.shape.gaps_out,

            -- Overlay mode
            affectStrut = false,
            overrideGaps = false,

            -- ------------------------------------------------
            -- Behavior
            -- ------------------------------------------------
            autoDrag = true,
            autoScroll = true,

            exitOnClick = true,
            switchOnDrop = true,
            exitOnSwitch = false,

            showNewWorkspace = true,
            showEmptyWorkspace = true,
            showSpecialWorkspace = false,

            -- Keep your existing gesture configuration
            disableGestures = true,

            -- Rendering
            disableBlur = true,
            dragAlpha = 0.25,

            exitKey = "Escape",
        }
    }
})
