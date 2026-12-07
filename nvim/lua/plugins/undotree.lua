return {
  "mbbill/undotree",
  config = function()
    vim.keymap.set("n", "<leader>ut", vim.cmd.UndotreeToggle, { desc = "UI: toggle undo tree" })
  end,
}
