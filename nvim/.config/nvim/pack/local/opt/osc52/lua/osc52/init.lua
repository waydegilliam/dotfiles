-- Minimal Neovim 0.12 OSC 52 clipboard integration for Rex and SSH,
-- built on Neovim's native `vim.ui.clipboard.osc52`.
local api = vim.api
local builtin_osc52 = require("vim.ui.clipboard.osc52")

---@class OSC52Env
---@field is_rex boolean
---@field is_ssh boolean
---@field is_tmux boolean
---@field has_local_clipboard boolean

---@class OSC52Options
---@field auto_yank boolean Auto-emit OSC 52 on yank when inside Rex or SSH

---@class OSC52SetupOpts
---@field auto_yank? boolean

---@class OSC52Module
---@field opts OSC52Options
---@field initialized boolean
---@field mode "none" | "clipboard" | "autocmd"
local M = {
	opts = {
		auto_yank = true,
	},
	initialized = false,
	mode = "none",
}

---@param name string
---@return boolean
local function has_env(name)
	local val = vim.env[name]
	return type(val) == "string" and val ~= ""
end

--- Detect whether a native local system clipboard provider is usable in this environment.
---@return boolean
local function detect_local_clipboard()
	if vim.fn.has("mac") == 1 and vim.fn.executable("pbcopy") == 1 then
		return true
	end
	if has_env("WAYLAND_DISPLAY") and vim.fn.executable("wl-copy") == 1 then
		return true
	end
	if has_env("DISPLAY") and (vim.fn.executable("xclip") == 1 or vim.fn.executable("xsel") == 1) then
		return true
	end
	return false
end

--- Inspect the current terminal/remote environment.
---@return OSC52Env
function M.detect_env()
	local is_rex = has_env("REX_SESSION")
		or has_env("REX_BLOCK")
		or has_env("REX_SERVER")
		or vim.env.TERM_PROGRAM == "rex"
	local is_ssh = has_env("SSH_CLIENT") or has_env("SSH_TTY") or has_env("SSH_CONNECTION")
	local is_tmux = has_env("TMUX")
	return {
		is_rex = is_rex,
		is_ssh = is_ssh,
		is_tmux = is_tmux,
		has_local_clipboard = detect_local_clipboard(),
	}
end

--- Non-blocking fallback paste returning the unnamed register lines so `p` never hangs waiting
--- for an OSC 52 read response.
---@return string[], string
local function fallback_paste()
	local lines = vim.fn.getreg('"', 1, true) --[[@as string[] ]]
	local regtype = vim.fn.getregtype('"')
	return lines, regtype
end

--- Configure `osc52` and wire Neovim's built-in OSC 52 transport for Rex and SSH.
---@param opts? OSC52SetupOpts
function M.setup(opts)
	M.opts = vim.tbl_extend("force", { auto_yank = true }, opts or {})
	M.initialized = true
	M.mode = "none"

	local augroup = api.nvim_create_augroup("OSC52Auto", { clear = true })
	if not M.opts.auto_yank then
		return
	end

	local env = M.detect_env()
	if not env.is_rex and not env.is_ssh then
		return
	end

	local copy_fn = builtin_osc52.copy("+")
	if not env.has_local_clipboard then
		vim.g.clipboard = {
			name = "osc52",
			copy = {
				["+"] = copy_fn,
				["*"] = copy_fn,
			},
			paste = {
				["+"] = fallback_paste,
				["*"] = fallback_paste,
			},
			cache_enabled = true,
		}
		M.mode = "clipboard"
	else
		api.nvim_create_autocmd("TextYankPost", {
			group = augroup,
			callback = function()
				local ev = vim.v.event
				local contents = ev and ev.regcontents or nil
				if type(contents) == "table" and #contents > 0 then
					pcall(copy_fn, contents, ev.regtype)
				end
			end,
		})
		M.mode = "autocmd"
	end
end

return M
