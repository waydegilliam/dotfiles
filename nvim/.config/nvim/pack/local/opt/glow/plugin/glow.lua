-- Sourced via `packadd glow`: register auto-preview autocmds and user commands.
local api = vim.api
local glow = require("glow")
local group = api.nvim_create_augroup("glow", { clear = true })

api.nvim_create_autocmd("BufWinEnter", {
	group = group,
	desc = "Auto-preview Markdown files with glow",
	callback = function(ev)
		vim.schedule(function()
			local win = api.nvim_get_current_win()
			if api.nvim_win_get_buf(win) == ev.buf and glow.should_auto_preview(ev.buf, win) then
				glow.open(ev.buf)
			end
		end)
	end,
})

api.nvim_create_autocmd("VimResized", {
	group = group,
	desc = "Resize active glow preview window",
	callback = function()
		glow.resize()
	end,
})

api.nvim_create_user_command("Glow", function()
	glow.open(0)
end, { desc = "Open full-screen Glow preview for the current buffer" })

api.nvim_create_user_command("GlowClose", function()
	glow.close()
end, { desc = "Close the active Glow preview" })

api.nvim_create_user_command("GlowToggle", function()
	glow.toggle(0)
end, { desc = "Toggle full-screen Glow preview for the current buffer" })

api.nvim_create_user_command("GlowDisable", function(cmd)
	if cmd.bang then
		vim.b.glow_disable = true
	else
		vim.g.glow_disable = true
	end
end, { bang = true, desc = "Disable automatic Glow preview (! for the current buffer only)" })

api.nvim_create_user_command("GlowEnable", function()
	vim.b.glow_disable = nil
	vim.g.glow_disable = nil
end, { desc = "Enable automatic Glow preview" })
