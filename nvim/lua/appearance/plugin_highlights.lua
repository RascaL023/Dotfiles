local M = {}

local function set_fg_keep_bg(name, fg)
  local current = vim.api.nvim_get_hl(0, { name = name })

  vim.api.nvim_set_hl(0, name, {
    fg = fg,
    bg = current.bg,
  })
end

function M.apply()
  local appearance = require("appearance")

  if appearance.fallback then
    return
  end

  local c = appearance.colors
  local set = vim.api.nvim_set_hl

  set(0, "AlphaHeader", {
    fg = c.magenta,
  })

  set(0, "AlphaBorder", {
    fg = c.border,
  })

  set(0, "AlphaButtons", {
    fg = c.button,
  })

  set(0, "AlphaFooter", {
    fg = c.footer,
  })

  set_fg_keep_bg("TelescopeBorder", c.border)
  set_fg_keep_bg("TelescopePromptBorder", c.magenta)
  set_fg_keep_bg("TelescopePromptTitle", c.magenta)
  set_fg_keep_bg("TelescopeResultsTitle", c.purple)
  set_fg_keep_bg("TelescopePreviewTitle", c.magenta)

  set(0, "SmoothCursor", {
    fg = c.accent2,
  })

  set(0, "SmoothCursorBody1", {
    fg = c.purple,
  })

  set(0, "SmoothCursorBody2", {
    fg = c.blue,
  })

  set(0, "SmoothCursorBody3", {
    fg = c.smooth_body3,
  })

  set(0, "SmoothCursorTail", {
    fg = c.smooth_tail,
  })

  set(0, "MiniIndentscopeSymbol", {
    fg = c.purple,
  })

  set(0, "MiniIndentscopeSymbolOff", {
    fg = c.magenta,
  })

  set(0, "MarkviewInlineCode", {
    bg = c.terminal_black,
    fg = c.fg,
  })

  set(0, "ZenNormal", {
    fg = c.fg,
    bg = "none",
  })

  set(0, "CheatModeN", {
    fg = c.blue,
    bold = true,
    default = true,
  })

  set(0, "CheatModeV", {
    fg = c.green,
    bold = true,
    default = true,
  })

  set(0, "CheatModeX", {
    fg = c.teal,
    bold = true,
    default = true,
  })

  set(0, "CheatModeI", {
    fg = c.yellow,
    bold = true,
    default = true,
  })

  set(0, "CheatModeO", {
    fg = c.red,
    bold = true,
    default = true,
  })

  set(0, "CheatModeT", {
    fg = c.accent2,
    bold = true,
    default = true,
  })

  set(0, "CheatModeS", {
    fg = c.purple,
    bold = true,
    default = true,
  })

  set(0, "DiagnosticOk", {
    fg = c.green2,
  })

  set(0, "DiagnosticUnderlineOk", {
    sp = c.green2,
    underline = true,
  })

  set(0, "DiagnosticDeprecated", {
    sp = c.dark3,
    strikethrough = true,
  })

  set(0, "Added", {
    fg = c.green2,
  })

  set(0, "Changed", {
    fg = c.blue2,
  })

  set(0, "Removed", {
    fg = c.red1,
  })

  set(0, "FloatShadow", {
    bg = c.bg_dark1,
  })

  set(0, "FloatShadowThrough", {
    bg = c.bg_dark1,
  })

  set(0, "NvimInternalError", {
    fg = c.bg,
    bg = c.red,
  })

  set(0, "RedrawDebugClear", {
    fg = c.bg,
    bg = c.yellow,
  })

  set(0, "RedrawDebugComposed", {
    fg = c.bg,
    bg = c.green2,
  })

  set(0, "RedrawDebugRecompose", {
    fg = c.bg,
    bg = c.red,
  })
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("AppearanceHighlights", { clear = true }),
    callback = M.apply,
  })
end

return M
