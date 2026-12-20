-- Startup screen
vim.api.nvim_create_augroup("StartupScreen", { clear = true })
vim.api.nvim_create_autocmd("VimEnter", {
	group = "StartupScreen",
	callback = function()
		require("config.ui.startup").setup()
	end,
})
vim.api.nvim_create_autocmd("VimResized", {
	group = "StartupScreen",
	callback = function()
		require("config.ui.startup").render()
	end,
})
vim.api.nvim_create_autocmd("BufEnter", {
	group = "StartupScreen",
	callback = function()
		require("config.ui.startup").restore_options()
	end,
})

-- Reload statusline on window/buffer change
vim.api.nvim_create_augroup("Statusline", { clear = true })
vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
	group = "Statusline",
	callback = function()
		require("config.ui.statusline").setup()
	end,
})

-- Reload winbar on window/buffer change
vim.api.nvim_create_augroup("Winbar", { clear = true })
vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
	group = "Winbar",
	callback = function()
		require("config.ui.winbar").setup()
	end,
})

-- Highlight yank
vim.api.nvim_create_augroup("HighlightYank", { clear = true })
vim.api.nvim_create_autocmd({ "TextYankPost" }, {
	group = "HighlightYank",
	callback = function()
		vim.hl.on_yank({ higroup = "IncSearch", timeout = 200 })
	end,
})

-- Reload tabline on tab change
vim.api.nvim_create_augroup("Tabline", { clear = true })
vim.api.nvim_create_autocmd({ "TabEnter" }, {
	group = "Tabline",
	callback = function()
		require("config.ui.tabline").setup()
	end,
})

-- Declarative filetype detection
vim.filetype.add({
	extension = {
		env = "sh",
		geojson = "json",
		pkl = "pkl",
		pcf = "pkl",
	},
	filename = {
		PklProject = "pkl",
	},
	pattern = {
		["%.env%..*"] = "sh",
		[".*/%.config/tmux/.*%.conf"] = "tmux",
	},
})
