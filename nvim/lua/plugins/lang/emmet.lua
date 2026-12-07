return {
  "mattn/emmet-vim",
  ft = { "html", "css", "javascript", "javascriptreact", "typescriptreact", "vue", "svelte" },
  init = function()
    vim.g.user_emmet_leader_key = "<C-l>"
    vim.g.user_emmet_mode = "i"
    vim.g.user_emmet_install_global = 0
  end,
  config = function()
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("UserEmmet", { clear = true }),
      pattern = { "html", "css", "javascript", "javascriptreact", "typescriptreact" },
      command = "EmmetInstall",
    })
  end,
}
