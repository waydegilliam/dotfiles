# ===== Environment Variables =================================================
# Disable Fish greeting
set fish_greeting ""

# Set default editor to Neovim
set -x EDITOR nvim

# Use ~/.config for XDG apps (lazygit, etc.)
set -gx XDG_CONFIG_HOME "$HOME/.config"

set -gx VIRTUAL_ENV_DISABLE_PROMPT true

# Set IPython directory
set -x IPYTHONDIR $HOME/.config/ipython

# Rustup and Cargo config directories, add Cargo to PATH
set -x RUSTUP_HOME $HOME/.config/rustup
set -x CARGO_HOME $HOME/.config/cargo
set -x PATH $HOME/.config/cargo/bin $PATH

# Add $HOME/.local/bin to path (pipx puts executables here)
set -x PATH $HOME/.local/bin $PATH

# pip
set -x PIP_DISABLE_PIP_VERSION_CHECK 1

# Use bat for manpager 
set -x MANPAGER "sh -c 'col -bx | bat -l man -p'"

switch (uname)
  case Darwin
    # brew
    fish_add_path /opt/homebrew/bin
    set -x HOMEBREW_NO_ENV_HINTS 1

    # nvim
    set -x PATH /opt/nvim-macos/bin $PATH

    # vscode
    fish_add_path /Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin

    # psql
    fish_add_path /opt/homebrew/opt/postgresql@16/bin/psql

    # eza
    set -x EZA_CONFIG_DIR $HOME/.config/eza

    # karabiner cli
    fish_add_path /Library/Application\ Support/org.pqrs/Karabiner-Elements/bin

    # oMLX cli shims
    fish_add_path $HOME/.omlx/bin

    # utm
    alias utmctl "/Applications/UTM.app/Contents/MacOS/utmctl"

    if test -x /Applications/Tailscale.app/Contents/MacOS/Tailscale
      alias tailscale /Applications/Tailscale.app/Contents/MacOS/Tailscale
    end

    # orbstack
    source ~/.orbstack/shell/init2.fish 2>/dev/null || :

  case Linux
    # Add nvim to $PATH
    set -x PATH /opt/nvim-linux64/bin $PATH

    # Cuda stuff
    set -x PATH /usr/local/cuda-11.3/bin $PATH
    set -x LD_LIBRARY_PATH /usr/local/cuda-11.3/lib64 $LD_LIBRARY_PATH
end

# Add bun to PATH
set -x PATH $HOME/.bun/bin $PATH

# fzf
set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden \
  --exclude .git \
  --exclude venv \
  --exclude .venv \
  --exclude __pycache__ \
  --exclude .mypy_cache \
  --exclude .ipynb_checkpoints \
  --exclude "*.egg-info" \
  --exclude .ruff_cache \
  --exclude .nitro \
  --exclude .output \
  --exclude .pytest_cache \
  --exclude .tanstack \
  --exclude node_modules \
  --exclude .pnpm-store \
  --exclude .uv-cache \
  --exclude .cache'


# ===== Abbreviations ==========================================================
abbr --add cx 'codex --profile default'


# ===== Aliases ================================================================
alias ls "ls -p -G"
alias la "ls -A"
alias ll "eza --long --group --group-directories-first --icons"
alias lla "ll --all"
alias tree "tree -l -C -a -I '.git' -I 'venv' -I '__pycache__' -I '*.egg-info' -I '*.ipynb_checkpoints' -I 'node_modules'"

alias g git
alias gs "git status"
alias ga "git add"
alias gb "git branch"
alias gbl "git branch --list"
alias gbd "git branch --delete"
alias gd "git diff"
alias gds "git diff --staged"
alias gc "git commit"
alias gci "git commit -m '.'"
alias gsl "git stash list"

alias t tmux
alias ts "tmux ls"
alias tk "tmux kill-session -t"
alias tks "tmux kill-server"

alias p python
alias python python3
alias pip "python -m pip"
alias wp "which python"
alias ipy ipython

alias d docker
alias dc docker-compose
alias dcl "docker ps -a"
alias dcp "docker container prune"
alias di "docker image"
alias dil "docker image ls"
alias dv "docker volume"
alias dvl "docker volume ls"
alias dn "docker network"
alias dnl "docker network ls"

alias uvr "uv run"

alias cat bat
alias c clear
alias logout exit
alias watch-gpu "watch -n0.1 nvidia-smi"
alias lg lazygit
alias tf terraform

switch (uname)
  case Darwin
    alias speedtest "networkQuality -v"
  case Linux
    alias speedtest "speedtest-cli"
end


# ===== Keybinds ==============================================================
# Vi mode (must be set before the insert-mode binds below)
set -g fish_key_bindings fish_vi_key_bindings

# Search through command history
bind -M insert \cp history-search-backward
bind -M insert \cn history-search-forward

# Exit insert mode 
bind -M insert -m default jk backward-char repaint-mode

# Yank visual selection to the system clipboard (like nvim's clipboard=unnamedplus)
bind -M visual -m default y "fish_clipboard_copy; commandline -f end-selection repaint-mode"

# ===== Tool setup ============================================================
# venv
set -e VIRTUAL_ENV
if test -d venv
  source ./venv/bin/activate.fish
end

# mise
mise activate fish | source

# aws
set -x AWS_PAGER "bat -l man -p"

if status is-interactive
  source "$__fish_config_dir/prompt.fish"
end
