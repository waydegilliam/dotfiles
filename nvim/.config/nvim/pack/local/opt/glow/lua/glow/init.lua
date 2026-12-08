-- Full-screen Markdown preview powered by `glow` inside a Neovim terminal float.
local api = vim.api

---@class GlowPreviewState
---@field win integer
---@field buf integer
---@field backdrop_win integer?
---@field source_buf integer
---@field width integer
---@field job_id integer?
---@field temp_file string?

---@class GlowOptions
---@field cmd string Executable name or path
---@field style string? Style name or JSON path (nil resolves from background)
---@field max_width integer? Maximum rendered column width (nil or <= 0 uses full width)
---@field auto_preview boolean Automatically open preview when opening a Markdown file
---@field close_keys string[] Normal-mode keys in the preview buffer that close it
---@field filetypes string[] Filetypes eligible for auto-preview
---@field args string[] Extra CLI arguments passed to `glow`

---@class GlowSetupOpts
---@field cmd? string
---@field style? string
---@field max_width? integer
---@field auto_preview? boolean
---@field close_keys? string[]
---@field filetypes? string[]
---@field args? string[]

---@type GlowOptions
local defaults = {
	cmd = "glow",
	style = nil,
	max_width = 120,
	auto_preview = true,
	close_keys = { "q" },
	filetypes = { "markdown" },
	args = {},
}

local M = {
	opts = defaults,
}

---@type GlowPreviewState?
local active = nil

---@param msg string
---@param level integer
local function notify(msg, level)
	vim.notify("[glow] " .. msg, level)
end

---@param win integer?
local function close_win(win)
	if win and api.nvim_win_is_valid(win) then
		pcall(api.nvim_win_close, win, true)
	end
end

---@param col integer
---@param width integer
---@param height integer
---@param extra? vim.api.keyset.win_config
---@return vim.api.keyset.win_config
local function float_config(col, width, height, extra)
	return vim.tbl_extend("force", {
		relative = "editor",
		row = 0,
		col = col,
		width = width,
		height = height,
	}, extra or {})
end

---@param enter boolean
---@param cfg vim.api.keyset.win_config
---@return integer win
---@return integer buf
local function open_float(enter, cfg)
	local buf = api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "glow"
	local win = api.nvim_open_win(buf, enter, vim.tbl_extend("force", { border = "none", style = "minimal" }, cfg))
	vim.wo[win].winhighlight = "NormalFloat:Normal"
	vim.wo[win].winbar = ""
	return win, buf
end

---@param opts? GlowSetupOpts
function M.setup(opts)
	M.opts = vim.tbl_extend("force", defaults, opts or {})
end

--- Resolve the `glow` style argument (explicit path/name or light/dark fallback).
---@return string style
---@return string? missing_path Expanded style path when configured path does not exist
function M.resolve_style()
	local style = M.opts.style
	if not style or style == "" then
		return vim.o.background
	end
	local expanded = vim.fn.expand(style)
	if (expanded:find("/", 1, true) or vim.endswith(expanded, ".json")) and not vim.uv.fs_stat(expanded) then
		return vim.o.background, expanded
	end
	return expanded
end

---@return { rows: integer, cols: integer, width: integer, col: integer }
local function compute_layout()
	local cols = math.max(1, vim.o.columns)
	local rows = math.max(1, vim.o.lines - vim.o.cmdheight)
	local max_width = M.opts.max_width
	local width = (max_width and max_width > 0) and math.min(cols, max_width) or cols
	return { rows = rows, cols = cols, width = width, col = math.floor((cols - width) / 2) }
end

---@return boolean
local function is_open()
	return active ~= nil and api.nvim_win_is_valid(active.win)
end

--- Return whether `bufnr` displayed in `win` should automatically open a preview.
---@param bufnr integer
---@param win integer
---@return boolean
function M.should_auto_preview(bufnr, win)
	if
		not M.opts.auto_preview
		or vim.g.glow_disable
		or is_open()
		or not api.nvim_buf_is_valid(bufnr)
		or not api.nvim_win_is_valid(win)
		or vim.b[bufnr].glow_disable
		or vim.b[bufnr].glow_auto_opened
		or vim.bo[bufnr].buftype ~= ""
		or vim.wo[win].diff
		or api.nvim_win_get_config(win).relative ~= ""
		or not vim.tbl_contains(M.opts.filetypes, vim.bo[bufnr].filetype)
	then
		return false
	end

	local lines = api.nvim_buf_get_lines(bufnr, 0, 2, false)
	if #lines == 0 or (#lines == 1 and lines[1] == "") then
		return false
	end

	return vim.fn.executable(M.opts.cmd) == 1
end

--- Close the active preview window and clean up associated resources.
---@return boolean closed
function M.close()
	local state = active
	active = nil
	if not state then
		return false
	end

	if state.job_id then
		pcall(vim.fn.jobstop, state.job_id)
	end
	if state.temp_file then
		pcall(vim.fn.delete, state.temp_file)
	end
	close_win(state.win)
	close_win(state.backdrop_win)
	return true
end

--- Open a full-screen `glow` preview for `bufnr` (defaults to the current buffer).
---@param bufnr? integer
---@return boolean opened
function M.open(bufnr)
	local source_buf = (bufnr and bufnr ~= 0) and bufnr or api.nvim_get_current_buf()
	if active and source_buf == active.buf and api.nvim_buf_is_valid(active.source_buf) then
		source_buf = active.source_buf
	end
	if not api.nvim_buf_is_valid(source_buf) then
		return false
	end
	if vim.fn.executable(M.opts.cmd) ~= 1 then
		notify("executable not found: " .. M.opts.cmd, vim.log.levels.WARN)
		return false
	end

	local temp_file = vim.fn.tempname() .. ".md"
	local ok_write, write_err = pcall(vim.fn.writefile, api.nvim_buf_get_lines(source_buf, 0, -1, false), temp_file)
	if not ok_write then
		notify("failed to write temp file: " .. tostring(write_err), vim.log.levels.ERROR)
		return false
	end

	M.close()

	local layout = compute_layout()
	local backdrop_win = layout.width < layout.cols
			and open_float(false, float_config(0, layout.cols, layout.rows, { focusable = false, zindex = 49 }))
		or nil
	local win, buf = open_float(true, float_config(layout.col, layout.width, layout.rows, { zindex = 50 }))
	vim.bo[buf].scrollback = 100000
	vim.wo[win].wrap = false

	local style = M.resolve_style()
	local argv = { M.opts.cmd, "-s", style, "-w", tostring(layout.width) }
	vim.list_extend(argv, M.opts.args)
	argv[#argv + 1] = temp_file

	local term = vim.env.TERM
	local job_id = vim.fn.jobstart(argv, {
		term = true,
		env = {
			COLORTERM = "truecolor",
			TERM = (term and term ~= "" and term ~= "dumb") and term or "xterm-256color",
		},
		on_exit = function(id, code)
			pcall(vim.fn.delete, temp_file)
			if not active or active.job_id ~= id then
				return
			end
			active.temp_file = nil
			active.job_id = nil
			if code ~= 0 then
				notify(("%s exited with code %d"):format(M.opts.cmd, code), vim.log.levels.WARN)
			end
		end,
	})

	active = {
		win = win,
		buf = buf,
		backdrop_win = backdrop_win,
		source_buf = source_buf,
		width = layout.width,
		job_id = job_id > 0 and job_id or nil,
		temp_file = temp_file,
	}
	if job_id <= 0 then
		M.close()
		notify("failed to start " .. M.opts.cmd, vim.log.levels.ERROR)
		return false
	end

	for _, key in ipairs(M.opts.close_keys) do
		vim.keymap.set("n", key, M.close, { buffer = buf, silent = true, nowait = true, desc = "Close Glow preview" })
	end
	vim.b[source_buf].glow_auto_opened = true

	api.nvim_create_autocmd("WinClosed", {
		pattern = tostring(win),
		once = true,
		callback = function()
			if active and active.win == win then
				M.close()
			end
		end,
	})

	return true
end

--- Toggle the full-screen preview for `bufnr`.
---@param bufnr? integer
function M.toggle(bufnr)
	if is_open() then
		M.close()
	else
		M.open(bufnr)
	end
end

--- Resize the active preview window (re-rendering when wrap width or backdrop need changes).
function M.resize()
	if not active or not api.nvim_win_is_valid(active.win) then
		return
	end

	local layout = compute_layout()
	local needs_backdrop = layout.width < layout.cols
	if
		(layout.width ~= active.width or (active.backdrop_win ~= nil) ~= needs_backdrop)
		and api.nvim_buf_is_valid(active.source_buf)
	then
		M.open(active.source_buf)
		return
	end

	if active.backdrop_win and api.nvim_win_is_valid(active.backdrop_win) then
		api.nvim_win_set_config(active.backdrop_win, float_config(0, layout.cols, layout.rows))
	end
	api.nvim_win_set_config(active.win, float_config(layout.col, layout.width, layout.rows))
end

return M
