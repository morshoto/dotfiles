export EDITOR="code --wait"
export LANG="ja_JP.UTF-8"

# User-local binaries (e.g., agy and local CLI tools).
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
