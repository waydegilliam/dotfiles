local ok, glow = pcall(require, "glow")
if not ok then
	print("'glow' not installed")
	return
end

glow.setup({
	style = vim.fs.joinpath(vim.env.HOME, ".config", "glow", "styles", "github-light.json"),
	close_keys = { "q", "<leader>v" },
})
