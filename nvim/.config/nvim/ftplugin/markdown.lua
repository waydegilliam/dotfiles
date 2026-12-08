vim.opt_local.wrap = true
vim.opt_local.linebreak = true

vim.keymap.set("n", "<leader>v", "<cmd>GlowToggle<cr>", { buffer = true, silent = true, desc = "Toggle Glow preview" })
