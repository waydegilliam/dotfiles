local ok, glow = pcall(require, "glow")
if not ok then
	print("'glow' not installed")
	return
end

local style = vim.env.GLAMOUR_STYLE
if not style or style == "" then
	style = vim.fs.joinpath(vim.env.HOME, ".config", "glow", "styles", "github-light.json")
end

glow.setup({
	style = style,
	close_keys = { "q", "<leader>v" },
})
