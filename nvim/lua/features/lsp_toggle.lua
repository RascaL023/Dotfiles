local M = {}

local disabled = {}

local function attached_servers(filetype)
  local names, seen = {}, {}

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[bufnr].filetype == filetype then
      for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
        if not seen[client.name] then
          seen[client.name] = true
          names[#names + 1] = client.name
        end
      end
    end
  end

  return names
end

local function stop_servers(filetype)
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[bufnr].filetype == filetype then
      for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
        client:stop(true)
      end
    end
  end
end

local function attach_buffer(bufnr)
  vim.api.nvim_exec_autocmds("FileType", { buffer = bufnr, modeline = false })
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

  attach_buffer(bufnr)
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

    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[bufnr].filetype == filetype then
        attach_buffer(bufnr)
      end
    end

    vim.notify("LSP enabled for filetype: " .. filetype, vim.log.levels.INFO)
    return
  end

  names = attached_servers(filetype)

  for _, name in ipairs(names) do
    vim.lsp.enable(name, false)
  end
  stop_servers(filetype)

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

  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("UserLspToggle", { clear = true }),
    callback = function(args)
      if not disabled[vim.bo[args.buf].filetype] then
        return
      end

      vim.lsp.buf_detach_client(args.buf, args.data.client_id)

      local client = vim.lsp.get_client_by_id(args.data.client_id)

      if client then
        client:stop(true)
      end
    end,
  })
end

return M
