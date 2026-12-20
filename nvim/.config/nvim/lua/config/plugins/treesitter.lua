local ok, treesitter = pcall(require, "nvim-treesitter.configs")
if not ok then
	print("'treesitter' not installed")
	return
end

treesitter.setup({
	ensure_installed = {
		"vim",
		"typescript",
		"http",
		"json",
		"fish",
		"python",
		"lua",
		"tsx",
		"html",
		"yaml",
		"javascript",
		"css",
		"vue",
		"svelte",
	},
	sync_install = true,
	highlight = {
		enable = false,
	},
	indent = {
		enable = false,
	},
	autotag = {
		enable = true,
	},
})

-- Wire nvim-ts-context-commentstring into Neovim's built-in `gc`/`gcc` commenting
local cs_ok, ts_cs = pcall(require, "ts_context_commentstring")
if cs_ok then
	ts_cs.setup({ enable_autocmd = false })
	local get_option = vim.filetype.get_option
	---@diagnostic disable-next-line: duplicate-set-field
	vim.filetype.get_option = function(filetype, option)
		return option == "commentstring" and require("ts_context_commentstring.internal").calculate_commentstring()
			or get_option(filetype, option)
	end
end
