-- Sourced via `packadd fmt`: register the format-on-save autocmd and commands.
local api = vim.api
local fmt = require("fmt")

api.nvim_create_autocmd("BufWritePre", {
	group = api.nvim_create_augroup("fmt", { clear = true }),
	desc = "Format on save",
	callback = function(ev)
		if vim.g.fmt_disable or vim.b[ev.buf].fmt_disable then
			return
		end
		fmt.format(ev.buf)
	end,
})

api.nvim_create_user_command("Format", function()
	fmt.format(0)
end, { desc = "Format the current buffer" })

api.nvim_create_user_command("FormatDisable", function(cmd)
	if cmd.bang then
		vim.b.fmt_disable = true
	else
		vim.g.fmt_disable = true
	end
end, { bang = true, desc = "Disable format on save (! for the current buffer only)" })

api.nvim_create_user_command("FormatEnable", function()
	vim.b.fmt_disable = nil
	vim.g.fmt_disable = nil
end, { desc = "Enable format on save" })
