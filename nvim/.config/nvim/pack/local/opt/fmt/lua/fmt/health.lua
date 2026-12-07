local M = {}

--- Report which formatters resolve to an executable (invoked by `:checkhealth fmt`).
function M.check()
	local fmt = require("fmt")

	vim.health.start("fmt")

	if vim.g.fmt_disable then
		vim.health.warn("Format on save is disabled globally (:FormatEnable to re-enable)")
	end

	-- Resolve relative to the working directory so project-local node_modules are found.
	local cwd = vim.fn.getcwd()
	local ctx = { bufnr = 0, filename = vim.fs.joinpath(cwd, "_"), dirname = cwd }

	local used = {}
	for _, steps in pairs(fmt.opts.formatters_by_ft) do
		for _, step in ipairs(steps) do
			if type(step) == "string" then
				used[step] = true
			end
		end
	end

	for _, name in ipairs(vim.tbl_keys(used)) do
		local formatter = fmt.opts.formatters[name]
		if not formatter then
			vim.health.error(name .. ": no formatter definition")
		else
			local bin = fmt.resolve(formatter, ctx)
			if bin then
				vim.health.ok(string.format("%s: %s", name, bin))
			else
				vim.health.warn(string.format("%s: `%s` not found", name, formatter.cmd))
			end
		end
	end
end

return M
