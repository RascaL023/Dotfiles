local M = {}

local function copy_resource()
  local source = vim.fn.expand("%:p")
  local target = source:gsub("/src/main/resources/", "/target/classes/")

  vim.fn.mkdir(vim.fn.fnamemodify(target, ":h"), "p")

  local ok, err = vim.uv.fs_copyfile(source, target)

  if not ok then
    vim.notify("Spring resource copy failed: " .. tostring(err), vim.log.levels.WARN)
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("SpringReload", { clear = true }),
    pattern = {
      "*/src/main/resources/static/**",
      "*/src/main/resources/templates/**",
    },
    callback = copy_resource,
  })
end

return M
