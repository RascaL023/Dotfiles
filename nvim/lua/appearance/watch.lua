-- Watches the palette root for the `current` symlink and the resolved theme
-- directory. inotify binds to an inode, not a path, so watching
-- `current/nvim` alone goes silent as soon as the symlink moves; the inner
-- watcher is re-armed against the new target instead.
local uv = vim.uv or vim.loop

local M = {}

local ROOT = vim.fn.expand("~/.myenv/theme/palette")
local LINK = "current"
local SUBDIR = "nvim"
local FILE = "theme.lua"
local DEBOUNCE_MS = 300

local root_handle, inner_handle, timer
local inner_dir, inner_name

local function close(handle)
  if handle and not handle:is_closing() then
    handle:close()
  end
end

local debounced

local function resolve_inner()
  local nvim_dir = uv.fs_realpath(ROOT .. "/" .. LINK .. "/" .. SUBDIR)

  if nvim_dir then
    return nvim_dir, FILE
  end

  local link_dir = uv.fs_realpath(ROOT .. "/" .. LINK)

  if link_dir then
    return link_dir, SUBDIR
  end

  return nil, nil
end

local function arm_inner()
  local dir, name = resolve_inner()

  if dir == inner_dir and name == inner_name then
    return
  end

  close(inner_handle)
  inner_handle = nil
  inner_dir, inner_name = dir, name

  if not dir then
    return
  end

  inner_handle = uv.new_fs_event()
  inner_handle:start(dir, {}, function(err, fname)
    if err or (fname and fname ~= inner_name) then
      return
    end
    debounced()
  end)
end

-- Re-arm before reloading: writes that land before the watcher exists are
-- picked up by the reload, later ones fire a new event.
local function fire()
  arm_inner()

  local real_nvim = uv.fs_realpath(ROOT .. "/" .. LINK .. "/" .. SUBDIR)

  if not (real_nvim and uv.fs_stat(real_nvim .. "/" .. FILE)) then
    return
  end

  local appearance = require("appearance")

  if appearance.reload then
    appearance.reload()
  end
end

debounced = function()
  timer:stop()
  timer:start(DEBOUNCE_MS, 0, vim.schedule_wrap(fire))
end

function M.start()
  if root_handle or not uv.fs_stat(ROOT) then
    return
  end

  timer = uv.new_timer()

  root_handle = uv.new_fs_event()
  root_handle:start(ROOT, {}, function(err, fname)
    if err or (fname and fname ~= LINK) then
      return
    end
    debounced()
  end)

  arm_inner()

  vim.api.nvim_create_autocmd("VimLeavePre", {
    once = true,
    callback = function()
      close(root_handle)
      close(inner_handle)
      close(timer)
    end,
  })
end

return M
