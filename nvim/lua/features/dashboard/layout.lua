local art = require("features.dashboard.art")
local quotes = require("features.dashboard.quotes")

local M = {}

local function build_buttons(dashboard)
  local buttons = {
      dashboard.button("e", "   New File", ":ene<CR>"),
      dashboard.button("f", "󰈞   Find File", ":Telescope find_files<CR>"),
      dashboard.button("g", "   Live Grep", ":Telescope live_grep<CR>"),
      dashboard.button("r", "   Recent", ":Telescope oldfiles<CR>"),
      dashboard.button("c", "   Config", ":e ~/.config/nvim/init.lua<CR>"),
      dashboard.button("q", "   Quit", ":qa<CR>"),
  }

  for _, button in ipairs(buttons) do
    button.opts.hl = "AlphaButtons"
    button.opts.hl_shortcut = "AlphaButtons"
  end

  return buttons
end

local function bordered_group(dashboard)
  local border_top = "┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓"
  local border_bottom = "┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛"

  return {
    type = "group",
    val = {
      { type = "text", val = border_top, opts = { hl = "AlphaBorder", position = "center" } },
      { type = "padding", val = 1 },
      dashboard.section.buttons,
      { type = "padding", val = 1 },
      { type = "text", val = border_bottom, opts = { hl = "AlphaBorder", position = "center" } },
    },
  }
end

function M.build(art_name)
  local dashboard = require("alpha.themes.dashboard")

  math.randomseed(os.time())

  dashboard.section.header.val = art.get(art_name)
  dashboard.section.header.opts.hl = "AlphaHeader"

  dashboard.section.buttons.val = build_buttons(dashboard)

  dashboard.section.footer.val = quotes[math.random(#quotes)]
  dashboard.section.footer.opts.hl = "AlphaFooter"

  dashboard.config.layout = {
    { type = "padding", val = 1 },
    dashboard.section.header,
    { type = "padding", val = 2 },
    bordered_group(dashboard),
    { type = "padding", val = 1 },
    dashboard.section.footer,
  }

  return dashboard.config
end

return M
