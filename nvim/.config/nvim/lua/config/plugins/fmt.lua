local ok, fmt = pcall(require, "fmt")
if not ok then
	print("'fmt' not installed")
	return
end

local oxfmt_project_configs = { ".oxfmtrc.json", ".oxfmtrc.jsonc", "oxfmt.config.ts" }
local oxfmt_global_config = vim.fs.joinpath(vim.env.HOME, ".config", "oxfmt", "config.json")

-- Apply oxlint's safe fixes (via its language server) before formatting
local oxlint_fix = fmt.lsp_command("oxlint", "oxc.fixAll")

local js = { oxlint_fix, "oxfmt" }

fmt.setup({
	formatters = {
		-- Use the project's oxfmt config if there is one, otherwise the global one
		oxfmt = {
			cmd = "oxfmt",
			node = true,
			args = function(ctx)
				local args = { "--stdin-filepath", ctx.filename }
				if not vim.fs.root(ctx.filename, oxfmt_project_configs) and vim.uv.fs_stat(oxfmt_global_config) then
					vim.list_extend(args, { "--config", oxfmt_global_config })
				end
				return args
			end,
			cwd = function(ctx)
				return vim.fs.root(ctx.filename, oxfmt_project_configs) or ctx.dirname
			end,
		},
	},
	formatters_by_ft = {
		lua = { "stylua" },
		python = { "ruff_organize_imports", "ruff_format" },
		fish = { "fish_indent" },
		javascript = js,
		javascriptreact = js,
		typescript = js,
		typescriptreact = js,
		css = { "oxfmt" },
		scss = { "oxfmt" },
		less = { "oxfmt" },
		html = { "oxfmt" },
		json = { "oxfmt" },
		jsonc = { "oxfmt" },
		yaml = { "oxfmt" },
		toml = { "oxfmt" },
		markdown = { "oxfmt" },
	},
})
