-- Diagnostic signs

local signs = {
	{ name = "DiagnosticSignError", text = "" },
	{ name = "DiagnosticSignWarn", text = "" },
	{ name = "DiagnosticSignHint", text = "" },
	{ name = "DiagnosticSignInfo", text = "" },
}
for _, sign in ipairs(signs) do
	vim.fn.sign_define(sign.name, { texthl = sign.name, text = sign.text, numhl = "" })
end

vim.diagnostic.config({
	virtual_text = true,
	signs = {
		active = signs,
	},
	severity_sort = true,
	float = {
		border = true,
	},
})

-- Capabilities

-- Used for UFO
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities.textDocument.foldingRange = {
	dynamicRegistration = false,
	lineFoldingOnly = true,
}

-- Used for CMP?
capabilities.textDocument.completion.completionItem.snippetSupport = true

-- LSP config

vim.lsp.config("*", {
	capabilities = capabilities,
})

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
	settings = {
		Lua = {
			runtime = {
				version = "LuaJIT",
			},
			diagnostics = {
				globals = { "vim" },
			},
			workspace = {
				library = vim.api.nvim_get_runtime_file("", true),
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

-- Fall back to the global oxlint config (and attach) outside projects that have their own
local oxlint_project_configs = {
	".oxlintrc.json",
	".oxlintrc.jsonc",
	"oxlint.config.ts",
	".config/oxlint/config.json",
}
local oxlint_global_config = vim.fs.joinpath(vim.env.HOME, ".config", "oxlint", "config.json")
local oxlint_before_init = vim.lsp.config.oxlint.before_init

-- Walk up from `dir` to the first directory holding a project oxlint config.
-- Returns the project root directory and the config file path, or nil.
local function find_project_config(dir)
	while dir and dir ~= "" do
		for _, rel in ipairs(oxlint_project_configs) do
			local path = vim.fs.joinpath(dir, rel)
			if vim.uv.fs_stat(path) then
				return dir, path
			end
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then
			break
		end
		dir = parent
	end
	return nil
end

enable("oxlint", {
	root_dir = function(bufnr, on_dir)
		local fname = vim.api.nvim_buf_get_name(bufnr)
		local root, _ = find_project_config(vim.fs.dirname(fname))
		on_dir(root or vim.fs.root(fname, { "package.json", ".git" }) or vim.fs.dirname(fname))
	end,
	before_init = function(params, config)
		local _, project_config = find_project_config(config.root_dir)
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
