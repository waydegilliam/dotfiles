function! Redir(cmd, rng, start, end)
	for win in range(winnr('$'), 1, -1)
		if getwinvar(win, 'scratch')
			call nvim_win_close(win_getid(win), v:true)
		endif
	endfor
	if a:cmd =~ '^!'
		let cmd = a:cmd =~ ' %'
			\ ? matchstr(substitute(a:cmd, ' %', ' ' . shellescape(escape(expand('%:p'), '\')), ''), '^!\zs.*')
			\ : matchstr(a:cmd, '^!\zs.*')
		if a:rng == 0
			let output = systemlist(cmd)
		else
			let output = systemlist(cmd, getline(a:start, a:end))
		endif
	else
		redir => output
		execute a:cmd
		redir END
		let output = split(output, "\n")
	endif
	vnew
	let w:scratch = 1
	setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile
	call setline(1, output)
endfunction

command! -nargs=1 -complete=command -range Redir silent call Redir(<q-args>, <range>, <line1>, <line2>)
