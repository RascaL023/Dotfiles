local M = {}

local MIN_TEXT_CONTRAST = 3

local function channels(hex)
  hex = hex:gsub("#", "")

  return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
end

local function luminance(hex)
  local function channel(value)
    value = value / 255

    return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
  end

  local r, g, b = channels(hex)

  return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
end

local function contrast(first, second)
  local a, b = luminance(first), luminance(second)

  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

local function legible(background, preferred, fallback)
  if contrast(background, preferred) >= MIN_TEXT_CONTRAST then
    return preferred
  end

  return fallback
end

function M.theme()
  local appearance = require("appearance")

  if appearance.fallback then
    return "auto"
  end

  local c = appearance.colors

  local function mode(accent)
    return {
      a = { bg = accent, fg = legible(accent, c.bg, c.fg), gui = "bold" },
      b = { bg = c.bg_highlight, fg = legible(c.bg_highlight, accent, c.fg_dark) },
      c = { bg = c.bg_statusline, fg = c.fg },
    }
  end

  return {
    normal = mode(c.accent),
    insert = mode(c.green2),
    visual = mode(c.purple),
    replace = mode(c.red),
    command = mode(c.yellow),
    terminal = mode(c.teal),
    inactive = {
      a = { bg = c.bg_statusline, fg = c.fg_dark },
      b = { bg = c.bg_statusline, fg = c.fg_dark },
      c = { bg = c.bg_statusline, fg = c.fg_dark },
    },
  }
end

return M
