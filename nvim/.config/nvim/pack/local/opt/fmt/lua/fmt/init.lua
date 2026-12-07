-- Minimal format-on-save: pipe the buffer through external formatters and apply only the changed lines.
local api = vim.api

---@class FmtContext
---@field bufnr integer
---@field filename string Absolute path of the buffer
---@field dirname string Directory containing the buffer

---@class FmtFormatter
---@field cmd string Executable name
---@field args? string[]|fun(ctx: FmtContext): string[] Arguments; the literal "$FILENAME" is replaced with the buffer path
---@field cwd? fun(ctx: FmtContext): string? Working directory (defaults to the buffer's directory)
---@field node? boolean Prefer `node_modules/.bin/<cmd>` from the buffer's ancestors over PATH

--- A step is either the name of a formatter, or a function that edits the buffer directly.
---@alias FmtStep string|fun(bufnr: integer)

---@class FmtOptions
---@field formatters_by_ft table<string, FmtStep[]> Steps run in order on save
---@field formatters table<string, FmtFormatter> Formatter definitions, by name
---@field lsp_fallback boolean Use LSP formatting for filetypes without configured steps
---@field timeout_ms integer Per-step timeout

---@class FmtSetupOpts
---@field formatters_by_ft? table<string, FmtStep[]>
---@field formatters? table<string, FmtFormatter>
---@field lsp_fallback? boolean
---@field timeout_ms? integer

---@type FmtOptions
local defaults = {
	formatters_by_ft = {},
	formatters = {
		stylua = {
			cmd = "stylua",
			args = { "--search-parent-directories", "--respect-ignores", "--stdin-filepath", "$FILENAME", "-" },
		},
		ruff_format = {
			cmd = "ruff",
			args = { "format", "--force-exclude", "--stdin-filename", "$FILENAME", "-" },
		},
		ruff_organize_imports = {
			cmd = "ruff",
			args = {
				"check",
				"--fix",
				"--force-exclude",
				"--select=I001",
				"--exit-zero",
				"--no-cache",
				"--stdin-filename",
				"$FILENAME",
				"-",
			},
		},
		oxfmt = { cmd = "oxfmt", args = { "--stdin-filepath", "$FILENAME" }, node = true },
		fish_indent = { cmd = "fish_indent" },
	},
	lsp_fallback = true,
	timeout_ms = 2000,
}

local M = {
	opts = vim.deepcopy(defaults),
}

---@type table<string, boolean>
local warned = {}

---@param msg string
---@param level integer
local function notify(msg, level)
	vim.notify("[fmt] " .. msg, level)
end

---@param msg string
local function warn_once(msg)
	if not warned[msg] then
		warned[msg] = true
		notify(msg, vim.log.levels.WARN)
	end
end

---@param opts? FmtSetupOpts
function M.setup(opts)
	M.opts = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
end

--- Find the executable for a formatter, preferring project-local node_modules when requested.
---@param formatter FmtFormatter
---@param ctx FmtContext
---@return string?
function M.resolve(formatter, ctx)
	if formatter.node then
		for dir in vim.fs.parents(ctx.filename) do
			local bin = vim.fs.joinpath(dir, "node_modules", ".bin", formatter.cmd)
			if vim.fn.executable(bin) == 1 then
				return bin
			end
		end
	end
	local bin = vim.fn.exepath(formatter.cmd)
	return bin ~= "" and bin or nil
end

---@param formatter FmtFormatter
---@param ctx FmtContext
---@return string[]
local function build_args(formatter, ctx)
	if type(formatter.args) == "function" then
		return formatter.args(ctx)
	end
	return vim.tbl_map(function(arg)
		return arg == "$FILENAME" and ctx.filename or arg
	end, formatter.args or {})
end

--- Run a formatter with `input` on stdin.
---@param formatter FmtFormatter
---@param ctx FmtContext
---@param input string
---@return string? output
---@return string? err
---@return boolean? missing True when the executable could not be found
local function run(formatter, ctx, input)
	local bin = M.resolve(formatter, ctx)
	if not bin then
		return nil, "executable not found: " .. formatter.cmd, true
	end

	local cmd = { bin, unpack(build_args(formatter, ctx)) }
	local cwd = formatter.cwd and formatter.cwd(ctx) or ctx.dirname
	local ok, proc = pcall(vim.system, cmd, { stdin = input, cwd = cwd, text = true })
	if not ok then
		return nil, tostring(proc)
	end

	local res = proc:wait(M.opts.timeout_ms)
	if res.code == 124 then
		return nil, string.format("timed out after %dms", M.opts.timeout_ms)
	end
	if res.code ~= 0 then
		local msg = vim.trim(res.stderr ~= "" and res.stderr or res.stdout or "")
		return nil, string.format("exit %d%s", res.code, msg ~= "" and (": " .. msg) or "")
	end
	if res.stdout == "" and input ~= "\n" then
		return nil, "formatter produced no output"
	end
	return res.stdout
end

--- Replace the buffer contents with `text`, touching only the lines that differ.
--- Preserves the cursor, marks, and folds outside changed regions.
---@param bufnr integer
---@param old_lines string[]
---@param text string
function M.apply(bufnr, old_lines, text)
	local old_text = table.concat(old_lines, "\n") .. "\n"
	if not vim.endswith(text, "\n") then
		text = text .. "\n"
	end
	if old_text == text then
		return
	end

	local new_lines = vim.split(text, "\n", { plain = true })
	table.remove(new_lines) -- trailing empty element from the final newline

	local hunks = vim.text.diff(old_text, text, { result_type = "indices", algorithm = "histogram" }) --[[@as integer[][] ]]
	-- Apply bottom-up so earlier line numbers stay valid.
	for i = #hunks, 1, -1 do
		local start_old, count_old, start_new, count_new = unpack(hunks[i])
		local replacement = vim.list_slice(new_lines, start_new, start_new + count_new - 1)
		-- For pure insertions, start_old is the line *after which* to insert.
		local start = count_old == 0 and start_old or start_old - 1
		api.nvim_buf_set_lines(bufnr, start, start + count_old, false, replacement)
	end
end

--- Run the configured steps for a buffer.
---@param bufnr? integer
function M.format(bufnr)
	bufnr = (bufnr == nil or bufnr == 0) and api.nvim_get_current_buf() or bufnr
	if not vim.bo[bufnr].modifiable then
		return
	end

	local filename = api.nvim_buf_get_name(bufnr)
	if filename == "" then
		return
	end

	local steps = M.opts.formatters_by_ft[vim.bo[bufnr].filetype]
	if not steps then
		if M.opts.lsp_fallback and #vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/formatting" }) > 0 then
			vim.lsp.buf.format({ bufnr = bufnr, timeout_ms = M.opts.timeout_ms })
		end
		return
	end

	---@type FmtContext
	local ctx = { bufnr = bufnr, filename = filename, dirname = vim.fs.dirname(filename) }

	for _, step in ipairs(steps) do
		if type(step) == "function" then
			local ok, err = pcall(step, bufnr)
			if not ok then
				notify(tostring(err), vim.log.levels.ERROR)
			end
		else
			local formatter = M.opts.formatters[step]
			if not formatter then
				warn_once("unknown formatter: " .. step)
			else
				local lines = api.nvim_buf_get_lines(bufnr, 0, -1, false)
				local output, err, missing = run(formatter, ctx, table.concat(lines, "\n") .. "\n")
				if output then
					M.apply(bufnr, lines, output)
				elseif missing then
					warn_once(step .. ": " .. err)
				else
					notify(step .. ": " .. err, vim.log.levels.ERROR)
				end
			end
		end
	end
end

--- Build a step that runs an LSP `workspace/executeCommand` on the buffer (e.g. oxlint's `oxc.fixAll`).
--- The server applies its edits via `workspace/applyEdit` before the request returns.
---@param client_name string
---@param command string
---@return fun(bufnr: integer)
function M.lsp_command(client_name, command)
	return function(bufnr)
		local client = vim.lsp.get_clients({ bufnr = bufnr, name = client_name })[1]
		if not client then
			return
		end
		local params = { command = command, arguments = { { uri = vim.uri_from_bufnr(bufnr) } } }
		local res, err = client:request_sync("workspace/executeCommand", params, M.opts.timeout_ms, bufnr)
		if not res then
			error(string.format("%s %s: %s", client_name, command, err or "request failed"))
		elseif res.err then
			error(string.format("%s %s: %s", client_name, command, res.err.message))
		end
	end
end

return M
