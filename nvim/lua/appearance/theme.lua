local palette = require("appearance.palette")

local M = {}

local warned_missing_keys = false

local function set_fg(hl, group, color)
  local current = hl[group]

  if type(current) == "table" then
    current.fg = color
  else
    hl[group] = { fg = color }
  end
end

local function apply_syntax_highlights(hl)
  local appearance = require("appearance")

  if appearance.fallback then
    return
  end

  local s = appearance.syntax

  local map = {
    { s.constant, "Constant", "@constant", "@constant.builtin" },
    { s.number, "Number", "Float", "@number", "@number.float" },
    { s.boolean, "Boolean", "@boolean" },
    { s.string, "String", "Character", "@string" },
    { s.special, "@string.escape" },
    { s.regex, "@string.regexp" },
    { s.identifier, "Identifier" },
    { s.variable, "@variable" },
    { s.builtin_variable, "@variable.builtin" },

    { s.parameter, "@variable.parameter" },
    { s.property, "@variable.member", "@property" },
    { s["function"], "Function", "@function", "@function.call" },
    { s.method, "@function.method", "@function.method.call" },
    { s.builtin, "@function.builtin" },
    { s.statement, "Statement", "Conditional", "Repeat", "Label" },
    { s.keyword, "Keyword", "@keyword", "@keyword.function" },
    { s["return"], "@keyword.return" },
    { s.exception, "@keyword.exception", "Exception" },

    {
      s.import,
      "PreProc",
      "Include",
      "Define",
      "Macro",
      "@keyword.import",
    },
    {
      s.operator,
      "@keyword.operator",
      "Operator",
      "@operator",
    },
    {
      s.type,
      "Type",
      "StorageClass",
      "Structure",
      "@type",
      "@type.builtin",
    },

    { s.class, "@constructor" },
    { s.special, "Special" },

    {
      s.punctuation,
      "Delimiter",
      "@punctuation.delimiter",
      "@punctuation.bracket",
      "@punctuation.special",
      "@tag.delimiter",
    },

    {
      s.decorator,
      "@attribute",
      "@attribute.builtin",
    },

    { s.tag, "@tag" },
    { s.attribute, "@tag.attribute" },
  }

  for _, entry in ipairs(map) do
    for i = 2, #entry do
      set_fg(hl, entry[i], entry[1])
    end
  end
end

function M.tokyonight_opts()
  local appearance = require("appearance")

  return {
    style = "night",
    transparent = true,

    -- The cache does not carry our custom palette into Util.bg/Util.fg.
    cache = false,

    on_colors = function(c)
      for key, value in pairs(appearance.colors) do
        c[key] = type(value) == "table" and vim.deepcopy(value) or value
      end

      -- TokyoNight captures Util.bg/Util.fg before on_colors runs.
      local Util = require("tokyonight.util")

      Util.bg = c.bg
      Util.fg = c.fg

      if not appearance.fallback and not warned_missing_keys then
        local missing = {}

        for key in pairs(require("tokyonight.colors.storm")) do
          if appearance.colors[key] == nil then
            missing[#missing + 1] = key
          end
        end

        if #missing > 0 then
          table.sort(missing)
          warned_missing_keys = true

          vim.notify(
            "[appearance] tokyonight keys not overridden: " .. table.concat(missing, ", "),
            vim.log.levels.WARN
          )
        end
      end
    end,

    on_highlights = function(hl, c)
      if appearance.fallback then
        return
      end

      local accent = appearance.palettes.extra.accent
      local box = palette.container_roles(appearance.palettes)
      local tertiary = accent.tertiary or accent.secondary
      local on_tertiary = accent.on_tertiary or appearance.palettes.background

      hl.Visual = { bg = box.primary, fg = box.on_primary }
      hl.VisualNOS = { bg = box.primary, fg = box.on_primary }

      hl.PmenuSel = { bg = box.primary, fg = box.on_primary }

      hl.Search = { bg = box.secondary, fg = box.on_secondary }
      hl.CurSearch = { bg = tertiary, fg = on_tertiary }
      hl.IncSearch = { bg = tertiary, fg = on_tertiary }

      hl.MatchParen = { bg = box.tertiary, fg = box.on_tertiary, bold = true }

      -- TokyoNight paints these with terminal_black, which is our inline-code
      -- background: nearly the same as bg, so the text disappears. The visible
      -- case is DiagnosticUnnecessary, used for dead code from Rust.
      for _, group in ipairs({
        "DiagnosticUnnecessary",
        "ComplHint",
        "CmpGhostText",
        "BlinkCmpGhostText",
        "CopilotSuggestion",
        "CopilotAnnotation",
        "CodeiumSuggestion",
        "SupermavenSuggestion",
      }) do
        set_fg(hl, group, c.fg_faint)
      end

      -- Inline code in markdown: TokyoNight's blue on the dark chip is too close
      -- in hue and low in contrast, so the plain text color wins.
      hl["@markup.raw.markdown_inline"] = {
        bg = c.terminal_black,
        fg = c.fg,
      }

      hl.CmpBorder = {
        fg = c.border,
      }

      hl.CmpDoc = {
        bg = "none",
        fg = c.fg,
      }

      hl.CmpPmenu = {
        bg = "none",
        fg = c.fg,
      }

      hl.StatusLine = {
        bg = c.bg_statusline,
        fg = c.fg,
      }

      -- TokyoNight inherits fg_gutter here, so the file name of an unfocused
      -- window lands on the gutter surface and disappears.
      hl.StatusLineNC = {
        bg = c.bg_statusline,
        fg = c.fg_dark,
      }

      -- nvim_set_hl replaces the whole group, so every transparency override
      -- has to restate the foreground TokyoNight already set.
      hl.NvimTreeNormal = {
        fg = c.fg_sidebar,
        bg = "none",
      }

      hl.NvimTreeNormalNC = {
        fg = c.fg_sidebar,
        bg = "none",
      }

      hl.NvimTreeEndOfBuffer = {
        bg = "none",
      }

      hl.NormalFloat = {
        fg = c.fg_float,
        bg = "none",
      }

      hl.FloatBorder = {
        fg = c.border,
      }

      hl.SnacksInputBorder = {
        fg = c.border,
      }

      hl.SnacksInputTitle = {
        fg = c.magenta,
      }

      hl.SnacksInputIcon = {
        fg = c.purple,
      }

      hl.SnacksInputNormal = {
        bg = "none",
        fg = c.fg,
      }

      for _, level in ipairs({ "Error", "Warn", "Info", "Debug", "Trace" }) do
        hl["SnacksNotifierBorder" .. level] = {
          fg = c.border,
        }

        hl["SnacksNotifierTitle" .. level] = {
          fg = c.purple,
        }

        hl["SnacksNotifierIcon" .. level] = {
          fg = c.blue,
        }

        hl["SnacksNotifierFooter" .. level] = {
          fg = c.border,
        }

        hl["SnacksNotifier" .. level] = {
          fg = c.fg,
        }
      end

      apply_syntax_highlights(hl)
    end,
  }
end

function M.setup()
  require("tokyonight").setup(M.tokyonight_opts())
  vim.cmd.colorscheme("tokyonight")
end

return M
