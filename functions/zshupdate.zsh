# Pull the managed zsh config repo and reload the current shell.
_zshupdate_symlink_managed_file() {
  local source_path="$1"
  local target_path="$2"
  local label="$3"

  if [[ ! -e "$source_path" ]]; then
    return 0
  fi

  mkdir -p "${target_path:h}" || return

  if [[ -L "$target_path" ]]; then
    local current_target
    current_target="$(readlink "$target_path" || true)"
    if [[ "$current_target" == "$source_path" ]]; then
      return 0
    fi
  fi

  if [[ -e "$target_path" || -L "$target_path" ]]; then
    local backup_path="${target_path}_backup_$(date +%Y%m%d_%H%M%S).bak"
    echo "zshupdate: backing up stale $label at $target_path to $backup_path"
    mv "$target_path" "$backup_path" || return
  fi

  ln -s "$source_path" "$target_path" || return
  echo "zshupdate: linked $label to $target_path"
}

_zshupdate_refresh_managed_links() {
  local config_dir="$1"

  _zshupdate_symlink_managed_file \
    "$config_dir/.config/starship.toml" \
    "$HOME/.config/starship.toml" \
    "Starship config"

  _zshupdate_symlink_managed_file \
    "$config_dir/.codex/AGENTS.md" \
    "$HOME/.codex/AGENTS.md" \
    "Codex global AGENTS.md"

  _zshupdate_symlink_managed_file \
    "$config_dir/.codex/AGENTS.md" \
    "$HOME/.claude/CLAUDE.md" \
    "Claude global CLAUDE.md"

  _zshupdate_symlink_managed_file \
    "$config_dir/.codex/AGENTS.md" \
    "$HOME/.gemini/GEMINI.md" \
    "Gemini/Antigravity global GEMINI.md"

  if [[ -d "$config_dir/.codex/skills" ]]; then
    local skill_dir skill_name
    for skill_dir in "$config_dir/.codex/skills"/*(N/); do
      skill_name="${skill_dir:t}"
      _zshupdate_symlink_managed_file \
        "$skill_dir" \
        "$HOME/.agents/skills/$skill_name" \
        "shared agent skill $skill_name" || return
      _zshupdate_symlink_managed_file \
        "$skill_dir" \
        "$HOME/.claude/skills/$skill_name" \
        "Claude skill $skill_name" || return
      _zshupdate_symlink_managed_file \
        "$skill_dir" \
        "$HOME/.gemini/config/skills/$skill_name" \
        "Gemini/Antigravity skill $skill_name" || return
    done
  fi
}

zshupdate() {
  local fast_mode=0

  case "$#" in
    0)
      ;;
    1)
      if [[ "$1" == "--fast" ]]; then
        fast_mode=1
      else
        echo "usage: zshupdate [--fast]" >&2
        return 2
      fi
      ;;
    *)
      echo "usage: zshupdate [--fast]" >&2
      return 2
      ;;
  esac

  local config_dir="${ZSHRC_CONFIG_DIR:-$HOME/.zshrc_config}"
  local zshrc_file="$HOME/.zshrc"

  if [[ ! -d "$config_dir" ]]; then
    echo "zshupdate: config directory not found: $config_dir" >&2
    return 1
  fi

  if [[ ! -f "$zshrc_file" ]]; then
    echo "zshupdate: zshrc not found: $zshrc_file" >&2
    return 1
  fi

  if ! command -v git >/dev/null 2>&1; then
    echo "zshupdate: git is not installed or not on PATH" >&2
    return 1
  fi

  if ! git -C "$config_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "zshupdate: $config_dir is not a git repository" >&2
    echo "zshupdate: clone this setup into ~/.zshrc_config before using zshupdate" >&2
    return 1
  fi

  echo "zshupdate: pulling $config_dir"
  git -C "$config_dir" pull --ff-only || return
  _zshupdate_refresh_managed_links "$config_dir" || return

  if (( ! fast_mode )) &&
    [[ -x "$config_dir/install.sh" || -r "$config_dir/install.sh" ]]; then
    local answer
    printf "zshupdate: run install.sh now? [y/N] "
    read -r answer
    case "$answer" in
      y|Y|yes|YES)
        echo "zshupdate: running $config_dir/install.sh"
        sh "$config_dir/install.sh" || return
        ;;
      *)
        echo "zshupdate: skipped install.sh"
        ;;
    esac
  elif (( ! fast_mode )); then
    echo "zshupdate: install.sh not found at $config_dir/install.sh"
  fi

  echo "zshupdate: reloading $zshrc_file"
  source "$zshrc_file"
}
