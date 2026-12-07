local M = {}

local disabled = {}

local function servers_for(filetype)
  local names = {}

  for name in pairs(require("lsp.servers")) do
    local ok, config = pcall(function()
      return vim.lsp.config[name]
    end)

    if ok and config and vim.tbl_contains(config.filetypes or {}, filetype) then
      names[#names + 1] = name
    end
  end

  return names
end

local function buffers_with(filetype)
  local buffers = {}

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[bufnr].filetype == filetype then
      buffers[#buffers + 1] = bufnr
    end
  end

  return buffers
end

local function stop_clients(filetype)
  for _, bufnr in ipairs(buffers_with(filetype)) do
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
      client:stop(true)
    end
  end
end

local function reattach(filetype)
  for _, bufnr in ipairs(buffers_with(filetype)) do
    vim.api.nvim_exec_autocmds("FileType", { buffer = bufnr, modeline = false })
  end
end

function M.is_filetype_disabled(filetype)
  return disabled[filetype] ~= nil
end

function M.toggle_buffer()
  local bufnr = vim.api.nvim_get_current_buf()
  local clients = vim.lsp.get_clients({ bufnr = bufnr })

  if #clients > 0 then
    for _, client in ipairs(clients) do
      vim.lsp.buf_detach_client(bufnr, client.id)
    end
    vim.notify("LSP detached from buffer", vim.log.levels.WARN)
    return
  end

  vim.api.nvim_exec_autocmds("FileType", { buffer = bufnr, modeline = false })
  vim.notify("LSP reattached to buffer", vim.log.levels.INFO)
end

function M.toggle_filetype()
  local filetype = vim.bo.filetype

  if filetype == "" then
    vim.notify("LSP: buffer has no filetype", vim.log.levels.WARN)
    return
  end

  local names = disabled[filetype]

  if names then
    for _, name in ipairs(names) do
      vim.lsp.enable(name, true)
    end
    disabled[filetype] = nil

    reattach(filetype)
    vim.notify("LSP enabled for filetype: " .. filetype, vim.log.levels.INFO)
    return
  end

  names = servers_for(filetype)

  for _, name in ipairs(names) do
    vim.lsp.enable(name, false)
  end
  stop_clients(filetype)

  disabled[filetype] = names
  vim.notify("LSP disabled for filetype: " .. filetype, vim.log.levels.WARN)
end

function M.setup()
  vim.api.nvim_create_user_command("LspToggleBuffer", M.toggle_buffer, {
    desc = "Toggle LSP for the current buffer",
  })
  vim.api.nvim_create_user_command("LspToggleFiletype", M.toggle_filetype, {
    desc = "Toggle LSP for the current filetype",
  })
end

return M
