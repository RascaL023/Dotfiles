local palette = require("appearance.palette")

local M = {
  icons = require("appearance.icons"),
  colors = palette.fallback_colors,
  syntax = {},
  palettes = nil,
  fallback = true,
}

-- In-place copy: other modules capture these tables, so identity must survive.
local function sync_in_place(dst, src)
  for key in pairs(dst) do
    if src[key] == nil then
      dst[key] = nil
    end
  end

  for key, value in pairs(src) do
    if type(value) == "table" then
      if type(dst[key]) ~= "table" then
        dst[key] = {}
      end
      sync_in_place(dst[key], value)
    else
      dst[key] = value
    end
  end
end

local function attach(data, colors)
  colors = colors or palette.build_colors(data)

  M.palettes = data
  M.syntax = data.extra.syntax

  if M.fallback or M.colors == palette.fallback_colors then
    M.colors = colors
  else
    sync_in_place(M.colors, colors)
  end

  M.fallback = false
  package.loaded["theme"] = data
  vim.g.markview_dark_bg = M.colors.bg
  vim.g.markview_light_bg = M.colors.bg
end

function M.setup()
  require("appearance.plugin_highlights").setup()
end

function M.reload()
  local data, err = palette.load()

  if not data then
    package.loaded["theme"] = M.palettes
    vim.notify(
      "[appearance] reload cancelled, keeping the previous palette: " .. tostring(err),
      vim.log.levels.WARN
    )
    return false
  end

  -- build_colors touches almost every key, so its pcall doubles as the
  -- completeness check: a broken palette is never installed.
  local ok_colors, colors = pcall(palette.build_colors, data)

  if not ok_colors then
    package.loaded["theme"] = M.palettes
    vim.notify(
      "[appearance] reload rejected, palette is incomplete: " .. tostring(colors),
      vim.log.levels.WARN
    )
    return false
  end

  if M.fallback then
    attach(data, colors)
  else
    sync_in_place(M.palettes, data)
    package.loaded["theme"] = M.palettes
    M.syntax = M.palettes.extra.syntax

    sync_in_place(M.colors, colors)
    vim.g.markview_dark_bg = M.colors.bg
    vim.g.markview_light_bg = M.colors.bg
  end

  local ok_paint = pcall(function()
    require("appearance.theme").setup()
  end)

  if not ok_paint then
    vim.notify("[appearance] palette updated, repaint failed", vim.log.levels.WARN)
  end

  -- smear-cursor takes hex strings at setup time, not highlight groups.
  local smear = package.loaded["smear_cursor"]

  if smear then
    smear.cursor_color = M.colors.magenta
    smear.transparent_bg_fallback_color = M.colors.bg_highlight
  end

  return true
end

local data, err = palette.load()

if data then
  local ok, attach_err = pcall(attach, data)

  if not ok then
    M.fallback = true
    M.palettes = nil
    M.syntax = {}
    M.colors = palette.fallback_colors

    vim.notify(
      "[appearance] palette incomplete, fallback colors in use: " .. tostring(attach_err),
      vim.log.levels.WARN
    )
  end
else
  vim.notify(
    "[appearance] palette unavailable, fallback colors in use: " .. tostring(err),
    vim.log.levels.WARN
  )
end

return M
