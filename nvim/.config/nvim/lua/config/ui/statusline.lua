local M = {}

M.statusline_filetype_exclude = { "", "NvimTree", "help", "Trouble", "fzf", "glow" }

local function escape_stl(str)
	return (str:gsub("%%", "%%%%"))
end

local function align(alignment)
	if alignment == "right" then
		return "%="
	end
	return ""
end

local function get_branch()
	local git_info = vim.b.gitsigns_status_dict
	if not git_info or git_info.head == "" then
		return ""
	end

	return table.concat({
		" %#StatuslineGitBranch#",
		"  ",
		escape_stl(git_info.head),
		" %#Statusline# ",
	})
end

local function get_filename()
	local fpath = vim.fn.fnamemodify(vim.fn.expand("%"), ":p:~")

	return table.concat({ " ", escape_stl(fpath), "%m " })
end

local function get_diagnostics()
	local severity = vim.diagnostic.severity
	local counts = {
		errors = #vim.diagnostic.get(0, { severity = severity.ERROR }),
		warnings = #vim.diagnostic.get(0, { severity = severity.WARN }),
		hints = #vim.diagnostic.get(0, { severity = severity.HINT }),
		info = #vim.diagnostic.get(0, { severity = severity.INFO }),
	}

	local parts = {}
	if counts.errors ~= 0 then
		parts[#parts + 1] = " %#StatuslineDiagnosticError# " .. counts.errors
	end
	if counts.warnings ~= 0 then
		parts[#parts + 1] = " %#StatuslineDiagnosticWarn# " .. counts.warnings
	end
	if counts.hints ~= 0 then
		parts[#parts + 1] = " %#StatuslineDiagnosticHint# " .. counts.hints
	end
	if counts.info ~= 0 then
		parts[#parts + 1] = " %#StatuslineDiagnosticInfo# " .. counts.info
	end

	return " " .. table.concat(parts) .. "%#StatusLine# "
end

local function get_filetype()
	return " " .. string.format(" %s ", escape_stl(vim.bo.filetype)) .. " "
end

local function get_line_info()
	return " Ln %l, Col %c "
end

local function get_zoomed_status()
	if vim.t.zoomed == 1 then
		return " %#StatuslineGitBranch# ZOOM %#Statusline#  "
	end

	return ""
end

local function get_lsp_status()
	local buf_clients = vim.lsp.get_clients({ bufnr = 0 })
	if #buf_clients == 0 then
		return ""
	end

	local buf_client_names = {}
	for _, client in ipairs(buf_clients) do
		buf_client_names[#buf_client_names + 1] = escape_stl(client.name)
	end

	return "[" .. table.concat(buf_client_names, ", ") .. "]"
end

local function get_lsp_progress()
	local s = vim.lsp.status()
	if s and s ~= "" then
		return " " .. escape_stl(s) .. " "
	end

	return ""
end

Statusline = {}

Statusline.setup = function()
	if vim.tbl_contains(M.statusline_filetype_exclude, vim.bo.filetype) then
		return ""
	end

	return table.concat({
		get_branch(),
		get_diagnostics(),
		get_filename(),
		align("right"),
		get_zoomed_status(),
		get_lsp_progress(),
		get_lsp_status(),
		get_line_info(),
		get_filetype(),
	})
end

M.setup = function()
	vim.o.statusline = "%!v:lua.Statusline.setup()"
end

return M
