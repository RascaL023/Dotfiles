local M = {}

local function close_zen_mode()
  local ok, view = pcall(require, "zen-mode.view")

  if ok and view.is_open() then
    require("zen-mode").close()
  end
end

local function with_confirmation(action)
  if not vim.bo.modified then
    action(false)
    return
  end

  vim.ui.select({ "Save", "Discard", "Cancel" }, { prompt = "Unsaved changes" }, function(choice)
    if choice == "Save" then
      action(true)
    elseif choice == "Discard" then
      action(false)
    end
  end)
end

function M.window()
  close_zen_mode()

  with_confirmation(function(save)
    vim.cmd(save and "write | quit" or "quit!")
  end)
end

function M.buffer()
  close_zen_mode()

  with_confirmation(function(save)
    if not save then
      vim.cmd("bdelete!")
      return
    end

    vim.cmd("write")
    vim.cmd("bdelete")
  end)
end

return M
