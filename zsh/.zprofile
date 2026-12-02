# Homebrew
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

export PATH="$HOME/.local/bin:$PATH"

# Volta (Node/npm/yarn/pnpm version manager)
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

# Machine-specific login settings (not tracked)
[ -f "$HOME/.zprofile.local" ] && source "$HOME/.zprofile.local"
