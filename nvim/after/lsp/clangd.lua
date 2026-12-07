local default_handler = vim.lsp.handlers["textDocument/publishDiagnostics"]

return {
  handlers = {
    ["textDocument/publishDiagnostics"] = function(err, result, ctx)
      if result and result.diagnostics then
        result.diagnostics = vim.tbl_filter(function(diagnostic)
          return not diagnostic.message:match("^In included file")
        end, result.diagnostics)
      end

      return default_handler(err, result, ctx)
    end,
  },
}
