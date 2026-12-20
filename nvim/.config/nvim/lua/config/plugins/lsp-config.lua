local oxc = require("config.oxc")

-- Diagnostics (Neovim 0.10+ declarative sign config)
vim.diagnostic.config({
	virtual_text = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "",
			[vim.diagnostic.severity.WARN] = "",
			[vim.diagnostic.severity.HINT] = "",
			[vim.diagnostic.severity.INFO] = "",
		},
	},
	severity_sort = true,
	float = {
		border = true,
	},
})

-- LSP config
local function enable(server, opts)
	if opts then
		vim.lsp.config(server, opts)
	end
	-- Skip servers that aren't installed (they're managed by mise) instead of erroring on every attach
	local cmd = vim.lsp.config[server].cmd
	if type(cmd) == "table" and vim.fn.executable(cmd[1]) == 0 then
		return
	end
	vim.lsp.enable(server)
end

enable("pyrefly", {
	filetypes = { "python" },
})

enable("vimls", {
	filetypes = { "vim" },
})

enable("lua_ls", {
	filetypes = { "lua" },
	on_init = function(client)
		local root = client.workspace_folders and client.workspace_folders[1] and client.workspace_folders[1].name
		if
			root
			and (
				vim.uv.fs_stat(vim.fs.joinpath(root, ".luarc.json"))
				or vim.uv.fs_stat(vim.fs.joinpath(root, ".luarc.jsonc"))
			)
		then
			return
		end
		client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua or {}, {
			runtime = { version = "LuaJIT" },
			workspace = {
				checkThirdParty = false,
				library = { vim.env.VIMRUNTIME },
			},
		})
	end,
	settings = {
		Lua = {
			diagnostics = {
				globals = { "vim" },
			},
			telemetry = {
				enable = false,
			},
		},
	},
	on_attach = function(client)
		client.server_capabilities.documentFormattingProvider = false
	end,
})

enable("rust_analyzer", {
	filetypes = { "rust" },
})

enable("html", {
	filetypes = { "html" },
	init_options = {
		configurationSection = { "html", "css", "javascript" },
		embeddedLanguages = {
			css = true,
			javascript = true,
		},
	},
	on_attach = function(client)
		client.server_capabilities.documentFormattingProvider = false
	end,
})

enable("cssls", {
	filetypes = { "css", "scss", "less" },
})

enable("tailwindcss")

enable("pkl", {
	cmd = { "pkl-lsp" },
	filetypes = { "pkl" },
	root_markers = { "PklProject", ".git" },
})

-- Formatting is handled by the local `fmt` plugin
enable("ruff")

-- Fall back to the global oxlint config outside projects that have their own data-only config
local oxlint_project_configs = {
	".oxlintrc.json",
	".oxlintrc.jsonc",
	".config/oxlint/config.json",
	".config/oxlint/config.jsonc",
}
local oxlint_global_config = vim.fs.joinpath(vim.env.HOME, ".config", "oxlint", "config.json")
local oxlint_before_init = vim.lsp.config.oxlint.before_init

enable("oxlint", {
	root_dir = function(bufnr, on_dir)
		local fname = vim.api.nvim_buf_get_name(bufnr)
		local root = oxc.find_project_config(vim.fs.dirname(fname), oxlint_project_configs)
		on_dir(root or vim.fs.root(fname, { "package.json", ".git" }) or vim.fs.dirname(fname))
	end,
	before_init = function(params, config)
		local _, project_config = oxc.find_project_config(config.root_dir, oxlint_project_configs)
		if project_config then
			config.settings = vim.tbl_extend("force", config.settings or {}, { configPath = project_config })
		elseif vim.uv.fs_stat(oxlint_global_config) then
			config.settings = vim.tbl_extend("force", config.settings or {}, { configPath = oxlint_global_config })
		end
		if oxlint_before_init then
			oxlint_before_init(params, config)
		end
	end,
})
