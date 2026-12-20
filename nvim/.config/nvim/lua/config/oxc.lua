-- Shared data-only config discovery for oxlint and oxfmt (excludes executable .js/.ts configs).
local M = {}

---@param dir string?
---@param candidates string[]
---@return string? root
---@return string? config_path
function M.find_project_config(dir, candidates)
	while dir and dir ~= "" do
		for _, rel in ipairs(candidates) do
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
	return nil, nil
end

return M
