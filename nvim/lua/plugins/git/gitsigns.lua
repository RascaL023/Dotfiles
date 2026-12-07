return {
  "lewis6991/gitsigns.nvim",
  event = "VeryLazy",
  opts = {
    signs = {
      add = { text = "▎" },
      change = { text = "▎" },
      delete = { text = "" },
      topdelete = { text = "" },
      changedelete = { text = "▎" },
      untracked = { text = "▎" },
    },
    on_attach = function(bufnr)
      local gs = package.loaded.gitsigns

      local function map(mode, lhs, rhs, opts)
        opts = opts or {}
        opts.buffer = bufnr
        vim.keymap.set(mode, lhs, rhs, opts)
      end

      map("n", "]h", function()
        if vim.wo.diff then
          return "]h"
        end
        vim.schedule(function()
          gs.next_hunk()
        end)
        return "<Ignore>"
      end, { expr = true, desc = "Git: next hunk" })

      map("n", "[h", function()
        if vim.wo.diff then
          return "[h"
        end
        vim.schedule(function()
          gs.prev_hunk()
        end)
        return "<Ignore>"
      end, { expr = true, desc = "Git: previous hunk" })

      map("n", "<leader>hs", gs.stage_hunk, { desc = "Git: stage hunk" })
      map("n", "<leader>hr", gs.reset_hunk, { desc = "Git: reset hunk" })
      map("v", "<leader>hs", function()
        gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
      end, { desc = "Git: stage selection" })
      map("v", "<leader>hr", function()
        gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
      end, { desc = "Git: reset selection" })
      map("n", "<leader>hS", gs.stage_buffer, { desc = "Git: stage buffer" })
      map("n", "<leader>hu", gs.undo_stage_hunk, { desc = "Git: undo stage" })
      map("n", "<leader>hR", gs.reset_buffer, { desc = "Git: reset buffer" })
      map("n", "<leader>hp", gs.preview_hunk, { desc = "Git: preview hunk" })
      map("n", "<leader>hb", function()
        gs.blame_line({ full = true })
      end, { desc = "Git: blame line" })
      map("n", "<leader>hd", gs.diffthis, { desc = "Git: diff this" })
    end,
  },
}
