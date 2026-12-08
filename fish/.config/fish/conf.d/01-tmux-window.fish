function __rename_tmux_window --on-variable PWD --description 'Change the tmux window to the current git directory name'
  status --is-command-substitution; and return

  # Only proceed if in tmux
  if test -z "$TMUX"
    return
  end

  # Don't change window name if a custom name was set
  set -l tmux_win_id (tmux display-message -p "#I")
  if tmux show-environment "tmux_win_$tmux_win_id" &>/dev/null
    return
  end

  # Git repo: show parent/repo name
  if git rev-parse --is-inside-work-tree &>/dev/null
    set -l repo_path (git rev-parse --show-toplevel)
    set -l repo_name (basename "$repo_path")
    set -l repo_parent (basename (dirname "$repo_path"))
    tmux rename-window -- "$repo_parent/$repo_name"
  end
end
