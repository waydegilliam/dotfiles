# ===== Environment Variables =================================================
# Set default editor to Neovim
set -gx EDITOR nvim

# Use ~/.config for XDG apps (lazygit, etc.)
set -gx XDG_CONFIG_HOME "$HOME/.config"

set -gx VIRTUAL_ENV_DISABLE_PROMPT true

# Set IPython directory
set -gx IPYTHONDIR "$HOME/.config/ipython"

# Rustup and Cargo config directories, add Cargo to PATH
set -gx RUSTUP_HOME "$HOME/.config/rustup"
set -gx CARGO_HOME "$HOME/.config/cargo"
fish_add_path -g "$HOME/.config/cargo/bin"

# Add $HOME/.local/bin and bun to PATH
fish_add_path -g "$HOME/.local/bin"
fish_add_path -g "$HOME/.bun/bin"

# pip
set -gx PIP_DISABLE_PIP_VERSION_CHECK 1

# Use bat for manpager and AWS pager
set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
set -gx AWS_PAGER "bat -l man -p"

# Shared Glow/Glamour theme
set -gx GLAMOUR_STYLE "$HOME/.config/glow/styles/github-light.json"

switch (uname)
  case Darwin
    fish_add_path -g /opt/homebrew/bin
    set -gx HOMEBREW_NO_ENV_HINTS 1

    fish_add_path -g "/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
    fish_add_path -g /opt/homebrew/opt/postgresql@16/bin
    fish_add_path -g "/Library/Application Support/org.pqrs/Karabiner-Elements/bin"
    fish_add_path -g "$HOME/.omlx/bin"

    set -gx EZA_CONFIG_DIR "$HOME/.config/eza"

    if test -f ~/.orbstack/shell/init2.fish
      source ~/.orbstack/shell/init2.fish
    end
end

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

# ===== Tool setup ============================================================
set -e VIRTUAL_ENV
mise activate fish | source

# ===== Interactive Shell =====================================================
if status is-interactive
  set -g fish_greeting ""

  # ===== Aliases ==============================================================
  switch (uname)
    case Darwin
      alias ls "ls -p -G"
      alias speedtest "networkQuality -v"
      alias utmctl "/Applications/UTM.app/Contents/MacOS/utmctl"
      if test -x /Applications/Tailscale.app/Contents/MacOS/Tailscale
        alias tailscale /Applications/Tailscale.app/Contents/MacOS/Tailscale
      end
    case Linux
      alias ls "ls -p --color=auto"
      alias speedtest "speedtest-cli"
  end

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
  alias dc "docker compose"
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

  # ===== Keybinds =============================================================
  # Vi mode (must be set before the insert-mode binds below)
  set -g fish_key_bindings fish_vi_key_bindings

  # Search through command history
  bind -M insert \cp history-search-backward
  bind -M insert \cn history-search-forward

  # Exit insert mode
  bind -M insert -m default jk backward-char repaint-mode

  # Yank visual selection to the system clipboard (like nvim's clipboard=unnamedplus)
  bind -M visual -m default y "fish_clipboard_copy; commandline -f end-selection repaint-mode"

  source "$__fish_config_dir/prompt.fish"
end
