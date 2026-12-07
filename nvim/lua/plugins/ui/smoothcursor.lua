return {
  "gen740/SmoothCursor.nvim",
  event = "BufReadPost",
  config = function()
    local theme = require("core.theme")

    require("smoothcursor").setup({
      autostart = true,
      speed = 40,
      intervals = 60,
      fancy = {
        enable = true,
        head = { cursor = theme.icons.cursor_head, texthl = "SmoothCursor", linehl = nil },
        body = {
          { cursor = theme.icons.cursor_body1, texthl = "SmoothCursorBody1" },
          { cursor = theme.icons.cursor_body2, texthl = "SmoothCursorBody2" },
          { cursor = theme.icons.cursor_body3, texthl = "SmoothCursorBody3" },
        },
        tail = { cursor = theme.icons.cursor_tail, texthl = "SmoothCursorTail" },
      },
    })
  end,
}
