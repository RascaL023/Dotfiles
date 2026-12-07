return {
  "gen740/SmoothCursor.nvim",
  event = "BufReadPost",
  config = function()
    local icons = require("appearance").icons

    require("smoothcursor").setup({
      autostart = true,
      speed = 40,
      intervals = 60,
      fancy = {
        enable = true,
        head = { cursor = icons.cursor_head, texthl = "SmoothCursor", linehl = nil },
        body = {
          { cursor = icons.cursor_body1, texthl = "SmoothCursorBody1" },
          { cursor = icons.cursor_body2, texthl = "SmoothCursorBody2" },
          { cursor = icons.cursor_body3, texthl = "SmoothCursorBody3" },
        },
        tail = { cursor = icons.cursor_tail, texthl = "SmoothCursorTail" },
      },
    })
  end,
}
