local M = {}

--- Verify Glow preview configuration (invoked by `:checkhealth glow`).
function M.check()
	local glow = require("glow")
	vim.health.start("glow")

	local bin = vim.fn.exepath(glow.opts.cmd)
	if bin ~= "" then
		vim.health.ok("executable: " .. bin)
	else
		vim.health.error(("`%s` executable not found in PATH"):format(glow.opts.cmd))
	end

	local style, missing = glow.resolve_style()
	if missing then
		vim.health.warn(("configured style file not found: %s (falling back to %s)"):format(missing, style))
	elseif glow.opts.style and glow.opts.style ~= "" then
		vim.health.ok("style: " .. style)
	else
		vim.health.info(("style: %s (derived from background)"):format(style))
	end

	if vim.g.glow_disable then
		vim.health.warn("Auto-preview is disabled globally (:GlowEnable to re-enable)")
	elseif glow.opts.auto_preview then
		vim.health.ok("Auto-preview on Markdown open is enabled")
	else
		vim.health.info("Auto-preview on Markdown open is disabled in setup()")
	end
end

return M
