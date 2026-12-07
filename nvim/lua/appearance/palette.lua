local M = {}

package.path = vim.fn.expand("~/.myenv/theme/palette/current/nvim/?.lua") .. ";" .. package.path

M.fallback_colors = {
  fg = "#c0caf5",
  bg = "#1a1b26",
  bg_dark = "#16161e",
  bg_highlight = "#292e42",
  magenta = "#bb9af7",
}

local BLUE0_ALPHA = 0.35
local BLUE7_ALPHA = 0.22
local FAINT_ALPHA = 0.45

local REQUIRED_SYNTAX = {
  "comment",
  "punctuation",
  "property",
  "parameter",
  "keyword",
  "statement",
  "return",
  "import",
  "decorator",
  "function",
  "method",
  "type",
  "class",
  "builtin",
  "string",
  "number",
  "boolean",
  "constant",
  "variable",
  "identifier",
  "operator",
  "regex",
  "builtin_variable",
  "special",
  "exception",
  "tag",
  "attribute",
}

local function blend(fg, bg, alpha)
  local function channels(hex)
    hex = hex:gsub("#", "")

    return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
  end

  local fr, fgc, fb = channels(fg)
  local br, bgc, bb = channels(bg)

  local function mix(f, b)
    return math.floor(math.min(math.max(0, alpha * f + (1 - alpha) * b), 255) + 0.5)
  end

  return string.format("#%02x%02x%02x", mix(fr, br), mix(fgc, bgc), mix(fb, bb))
end

function M.container_roles(d)
  local accent = d.extra.accent

  return d.extra.container
    or {
      primary = accent.primary,
      on_primary = d.background,
      secondary = accent.secondary,
      on_secondary = d.background,
      tertiary = accent.tertiary or accent.secondary,
      on_tertiary = d.background,
    }
end

local function check_palette(d)
  local syntax = d.extra.syntax
  local missing = {}

  for _, key in ipairs(REQUIRED_SYNTAX) do
    if type(syntax[key]) ~= "string" then
      missing[#missing + 1] = "extra.syntax." .. key
    end
  end

  local ansi = d.colors

  if type(ansi) ~= "table" then
    missing[#missing + 1] = "colors"
  else
    for i = 1, 16 do
      if type(ansi[i]) ~= "string" then
        missing[#missing + 1] = ("colors[%d]"):format(i - 1)
      end
    end
  end

  if #missing > 0 then
    error("incomplete palette: " .. table.concat(missing, ", "), 0)
  end
end

function M.load()
  package.loaded["theme"] = nil

  local ok, palette = pcall(require, "theme")

  if not ok or type(palette) ~= "table" or not palette.extra then
    return nil, palette
  end

  return palette
end

function M.build_colors(d)
  check_palette(d)

  local layer = d.extra.layer
  local text = d.extra.text
  local border = d.extra.border
  local status = d.extra.status
  local fg = d.extra.fg
  local syntax = d.extra.syntax
  local accent = d.extra.accent
  local containers = M.container_roles(d)
  local ui = d.extra.ui

  local base = layer.base

  local function ansi(i)
    return d.colors[i + 1]
  end

  local blue = syntax["function"]
  local blue0 = blend(blue, base, BLUE0_ALPHA)
  local blue7 = blend(blue, base, BLUE7_ALPHA)

  local green = syntax.string
  local teal = ansi(14)
  local yellow = syntax.constant
  local orange = syntax.import
  local magenta = syntax.statement
  local purple = syntax.keyword
  local red = status.critical
  local dark5 = fg.dim_muted

  -- TokyoNight paints line numbers and inactive statuslines with fg_gutter, so
  -- the token has to read as text; the gutter surface alone sits on top of the
  -- background.
  local fg_gutter = blend(text.muted, ui.gutter, 0.9)
  local fg_faint = blend(text.muted, syntax.comment, FAINT_ALPHA)

  return {
    bg = layer.base,
    bg_dark = layer.mantle,
    bg_dark1 = layer.crust,
    bg_highlight = layer.surface_raised,
    fg = d.foreground,
    fg_dark = text.muted,
    fg_gutter = fg_gutter,

    comment = syntax.comment,

    dark3 = fg.dim,
    dark5 = dark5,

    terminal_black = blend(accent.primary, layer.crust, 0.12),

    red = red,
    red1 = status.error,

    green = green,
    green1 = syntax.property,
    green2 = status.success,

    yellow = yellow,
    orange = orange,

    blue = blue,
    blue1 = syntax.type,
    blue2 = status.info,
    blue5 = syntax.operator,
    blue6 = syntax.regex,

    cyan = ansi(6),
    teal = teal,

    purple = purple,
    magenta = magenta,
    magenta2 = syntax.special,

    blue0 = blue0,
    blue7 = blue7,

    git = {
      add = status.success,
      change = accent.primary,
      delete = status.error,
      ignore = fg.dim,
    },

    black = layer.crust,
    border = border.medium,
    border_highlight = border.active,

    bg_popup = layer.mantle,
    bg_float = layer.mantle,
    bg_sidebar = layer.mantle,
    bg_statusline = ui.bg_statusline,

    bg_visual = containers.primary,
    bg_search = containers.secondary,

    fg_sidebar = text.muted,
    fg_float = d.foreground,
    fg_faint = fg_faint,

    error = status.error,
    warning = status.warning,
    info = status.info,
    hint = accent.tertiary or teal,
    todo = blue,

    diff = {
      add = blend(status.success, base, 0.25),
      delete = blend(status.error, base, 0.25),
      change = blend(blue, base, 0.15),
      text = blue7,
    },

    rainbow = {
      blue,
      yellow,
      green,
      teal,
      magenta,
      purple,
      orange,
      red,
    },

    terminal = {
      black = ansi(0),
      black_bright = ansi(8),

      red = ansi(1),
      red_bright = ansi(9),

      green = ansi(2),
      green_bright = ansi(10),

      yellow = ansi(3),
      yellow_bright = ansi(11),

      blue = ansi(4),
      blue_bright = ansi(12),

      magenta = ansi(5),
      magenta_bright = ansi(13),

      cyan = ansi(6),
      cyan_bright = ansi(14),

      white = ansi(7),
      white_bright = ansi(15),
    },

    button = blue,
    footer = syntax.comment,

    smooth_body3 = teal,
    smooth_tail = dark5,

    accent = accent.primary,
    accent2 = accent.secondary,

    cursor = d.cursor,
  }
end

return M
