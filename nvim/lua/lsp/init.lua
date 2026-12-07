local M = {}

function M.setup()
  vim.lsp.config("*", { capabilities = require("lsp.capabilities").make_client_capabilities() })

  local names = {}

  for name, config in pairs(require("lsp.servers")) do
    vim.lsp.config(name, config)
    names[#names + 1] = name
  end

  vim.lsp.enable(names)
  require("lsp.toggle").setup()
end

return M
