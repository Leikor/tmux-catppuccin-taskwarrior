#!/usr/bin/env bash
# Shared helpers for tmux-catppuccin-taskwarrior

get_tmux_option() {
  local option="$1"
  local default_value="$2"
  local option_value

  option_value="$(tmux show-option -gqv "$option" 2>/dev/null)"
  if [[ -z "$option_value" ]]; then
    echo "$default_value"
  else
    echo "$option_value"
  fi
}

set_tmux_option() {
  local option="$1"
  local value="$2"
  tmux set-option -gq "$option" "$value"
}

# Resolve a catppuccin / tmux color option to a concrete value.
# Accepts:
#   #{@thm_peach}  |  #{E:@thm_peach}  |  @thm_peach  |  #fab387  |  colourN
resolve_color() {
  local raw="$1"
  local key value

  if [[ -z "$raw" ]]; then
    echo ""
    return
  fi

  # Already a concrete color
  if [[ "$raw" =~ ^#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$ ]] || [[ "$raw" =~ ^colour[0-9]+$ ]]; then
    echo "$raw"
    return
  fi

  # Strip tmux format wrappers: #{E:@thm_x} / #{@thm_x}
  key="$raw"
  key="${key#\#\{E:}"
  key="${key#\#\{}"
  key="${key%\}}"

  # Normalize bare thm_ names
  if [[ "$key" == thm_* ]]; then
    key="@${key}"
  fi

  if [[ "$key" == @* ]]; then
    value="$(tmux show-option -gqv "$key" 2>/dev/null)"
    if [[ -n "$value" ]]; then
      echo "$value"
      return
    fi
  fi

  # Fall back to the raw value (may already be usable by tmux)
  echo "$raw"
}

plugin_root() {
  # scripts/ -> plugin root
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}
