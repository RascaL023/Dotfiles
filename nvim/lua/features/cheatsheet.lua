local M = {}

local mode_info = {
  n = { label = "N", hl = "CheatModeN" },
  x = { label = "X", hl = "CheatModeX" },
  i = { label = "I", hl = "CheatModeI" },
  t = { label = "T", hl = "CheatModeT" },
}

function M.show()
  local entries = {}

  for mode, info in pairs(mode_info) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      if map.desc and map.desc ~= "" then
        entries[#entries + 1] = {
          mode = mode,
          badge = info.label,
          hl_group = info.hl,
          lhs = map.lhs,
          desc = map.desc,
        }
      end
    end
  end

  if #entries == 0 then
    vim.notify("No keymaps registered", vim.log.levels.INFO)
    return
  end

  table.sort(entries, function(a, b)
    if a.mode ~= b.mode then
      return a.mode < b.mode
    end

    return a.desc < b.desc
  end)

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local entry_display = require("telescope.pickers.entry_display")

  local displayer = entry_display.create({
    separator = " │ ",
    items = {
      { width = 3 },
      { width = 28 },
      { remaining = true },
    },
  })

  pickers
    .new({}, {
      prompt_title = ("Keymaps (%d)"):format(#entries),
      finder = finders.new_table({
        results = entries,
        entry_maker = function(entry)
          return {
            value = entry,
            display = function(item)
              return displayer({
                { item.value.badge, item.value.hl_group },
                item.value.lhs,
                item.value.desc,
              })
            end,
            ordinal = entry.desc .. " " .. entry.lhs .. " " .. entry.mode,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = false,
      attach_mappings = function(_, map)
        map({ "i", "n" }, "<CR>", function(prompt_bufnr)
          actions.close(prompt_bufnr)
        end)
        return true
      end,
    })
    :find()
end

return M
