local M = {}

local term = nil

local function visual_selection()
  local register = vim.fn.getreg('"')

  vim.cmd('normal! "vy')

  local selected = vim.fn.getreg('"')

  vim.fn.setreg('"', register)

  return selected
end

local function send(command)
  local bufnr = term.buf
  local channel = vim.bo[bufnr].channel

  if channel and channel > 0 then
    vim.api.nvim_chan_send(channel, command)
    return
  end

  vim.api.nvim_create_autocmd("TermOpen", {
    once = true,
    buffer = bufnr,
    callback = function()
      vim.api.nvim_chan_send(vim.bo[bufnr].channel, command)
    end,
  })
end

function M.ask()
  local selected = visual_selection()

  if selected == "" then
    vim.notify("No text selected", vim.log.levels.WARN)
    return
  end

  require("snacks").input({
    prompt = "Ask AI: ",
    default = "",
    expand = true,
  }, function(prompt)
    if not prompt or prompt == "" then
      return
    end

    local path = vim.fn.tempname() .. ".txt"
    local file = assert(io.open(path, "w"))

    file:write(selected)
    file:close()

    local escaped = prompt:gsub("'", "'\\''")

    if not term or not term:buf_valid() then
      term = require("snacks").terminal("fish", {
        auto_close = false,
        interactive = true,
        win = {
          position = "float",
          border = "rounded",
          height = 0.8,
          width = 0.8,
        },
      })
    elseif not term:win_valid() then
      term:show()
    end

    send(string.format("ai_chat '%s' '%s'\n", escaped, path))
  end)
end

function M.toggle()
  if not term then
    vim.notify("No AI chat session yet", vim.log.levels.INFO)
    return
  end

  if term:win_valid() then
    vim.api.nvim_win_close(term.win, true)
  elseif term:buf_valid() then
    term.opts.buf = term.buf
    term:show()
  else
    vim.notify("The AI chat session has ended", vim.log.levels.INFO)
    term = nil
  end
end

return M
