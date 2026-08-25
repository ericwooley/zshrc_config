# Environment variables and local machine overrides.

if [[ -f "$HOME/.zshrc_local" ]]; then
  source "$HOME/.zshrc_local"
elif [[ -f "$HOME/.zsh_local" ]]; then
  source "$HOME/.zsh_local"
fi

export N_PREFIX="${N_PREFIX:-$HOME/.local/n}"

typeset -U path PATH
path=("$ZSHRC_CONFIG_DIR/bin" "$N_PREFIX/bin" "$HOME/.local/go/bin" "$HOME/.local/bin" $path)
export PATH

# fastAI.
export FASTAI_DEFAULT_PROVIDER="${FASTAI_DEFAULT_PROVIDER:-openrouter}"
export FASTAI_DEFAULT_MODEL="${FASTAI_DEFAULT_MODEL:-deepseek/deepseek-v4-flash}"
export FASTAI_DEFAULT_PERMISSIONS="${FASTAI_DEFAULT_PERMISSIONS:-read}"

# User Options
export EDITOR=nvim
