eval "$(/opt/homebrew/bin/brew shellenv)"

# oMLX CLI shims
case ":$PATH:" in
  *":$HOME/.omlx/bin:"*) ;;
  *) export PATH="$HOME/.omlx/bin:$PATH" ;;
esac
