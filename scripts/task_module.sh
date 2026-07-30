#!/usr/bin/env bash
# Render a Catppuccin-styled Taskwarrior status module.
# Prints the full module (separators + icon + text) or nothing when
# there is no active task — so the status segment disappears cleanly.

set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$CURRENT_DIR/helpers.sh"

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------
CACHE_TTL="$(get_tmux_option "@taskwarrior_cache_ttl" "15")"
CACHE_FILE="$(get_tmux_option "@taskwarrior_cache_file" "${TMPDIR:-/tmp}/tmux-catppuccin-taskwarrior-${UID:-$(id -u)}.cache")"

ICON="$(get_tmux_option "@catppuccin_task_icon" "󰄴 ")"
COLOR_RAW="$(get_tmux_option "@catppuccin_task_color" "#{@thm_peach}")"
SEPARATOR="$(get_tmux_option "@catppuccin_task_separator" " • ")"

PROJECT_ICON="$(get_tmux_option "@catppuccin_task_project_icon" "")"
NAME_ICON="$(get_tmux_option "@catppuccin_task_name_icon" "")"
DUE_ICON="$(get_tmux_option "@catppuccin_task_due_icon" "󰥔 ")"

# Optional full-text override. If set, used instead of assembled fields.
# May contain the literal tokens {project} {name} {due}.
TEXT_OVERRIDE="$(get_tmux_option "@catppuccin_task_text" "")"

# Optional per-field text overrides (static strings; empty = use live data)
PROJECT_TEXT_OVERRIDE="$(get_tmux_option "@catppuccin_task_project_text" "")"
NAME_TEXT_OVERRIDE="$(get_tmux_option "@catppuccin_task_name_text" "")"
DUE_TEXT_OVERRIDE="$(get_tmux_option "@catppuccin_task_due_text" "")"

SHOW_PROJECT="$(get_tmux_option "@catppuccin_task_show_project" "yes")"
SHOW_NAME="$(get_tmux_option "@catppuccin_task_show_name" "yes")"
SHOW_DUE="$(get_tmux_option "@catppuccin_task_show_due" "yes")"

# Catppuccin chrome (inherit theme)
LEFT_SEP="$(get_tmux_option "@catppuccin_status_left_separator" "")"
RIGHT_SEP="$(get_tmux_option "@catppuccin_status_right_separator" "█")"
MIDDLE_SEP="$(get_tmux_option "@catppuccin_status_middle_separator" "")"
CONNECT_SEP="$(get_tmux_option "@catppuccin_status_connect_separator" "yes")"

ICON_FG="$(resolve_color "$(get_tmux_option "@catppuccin_status_task_icon_fg" "#{@thm_crust}")")"
TEXT_FG="$(resolve_color "$(get_tmux_option "@catppuccin_status_task_text_fg" "#{@thm_fg}")")"
TEXT_BG="$(resolve_color "$(get_tmux_option "@catppuccin_status_task_text_bg" "$(get_tmux_option "@catppuccin_status_module_text_bg" "#{@thm_surface_0}")")")"
ICON_BG="$(resolve_color "$COLOR_RAW")"

# Fallbacks if catppuccin is not loaded
[[ -z "$ICON_BG" ]] && ICON_BG="#fab387"   # mocha peach
[[ -z "$ICON_FG" ]] && ICON_FG="#11111b"   # mocha crust
[[ -z "$TEXT_FG" ]] && TEXT_FG="#cdd6f4"   # mocha text
[[ -z "$TEXT_BG" ]] && TEXT_BG="#313244"   # mocha surface_0

# ---------------------------------------------------------------------------
# Cache
# ---------------------------------------------------------------------------
read_cache() {
  if [[ ! -f "$CACHE_FILE" ]]; then
    return 1
  fi

  local now mtime age
  now="$(date +%s)"

  if stat -c %Y "$CACHE_FILE" >/dev/null 2>&1; then
    mtime="$(stat -c %Y "$CACHE_FILE")"
  else
    mtime="$(stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0)"
  fi

  age=$(( now - mtime ))
  if (( age > CACHE_TTL )); then
    return 1
  fi

  cat "$CACHE_FILE"
  return 0
}

write_cache() {
  local dir
  dir="$(dirname "$CACHE_FILE")"
  mkdir -p "$dir" 2>/dev/null || true
  # Use a temp file then mv for atomicity
  local tmp="${CACHE_FILE}.$$"
  printf '%s' "$1" >"$tmp" 2>/dev/null && mv -f "$tmp" "$CACHE_FILE" 2>/dev/null || {
    rm -f "$tmp" 2>/dev/null || true
  }
}

# Cache payload formats:
#   EMPTY
#   DATA\tproject\tdescription\tdue
cached="$(read_cache || true)"
if [[ -z "${cached:-}" ]]; then
  row="$("$CURRENT_DIR/task_query.sh" || true)"
  if [[ -z "$row" ]]; then
    write_cache "EMPTY"
    exit 0
  fi
  write_cache "DATA	${row}"
  cached="DATA	${row}"
fi

if [[ "$cached" == "EMPTY" ]]; then
  exit 0
fi

# Strip DATA prefix
payload="${cached#DATA	}"
IFS=$'\t' read -r project description due <<<"$payload"

# Apply field overrides
if [[ -n "$PROJECT_TEXT_OVERRIDE" ]]; then
  project="$PROJECT_TEXT_OVERRIDE"
fi
if [[ -n "$NAME_TEXT_OVERRIDE" ]]; then
  description="$NAME_TEXT_OVERRIDE"
fi
if [[ -n "$DUE_TEXT_OVERRIDE" ]]; then
  due_label="$DUE_TEXT_OVERRIDE"
else
  due_label=""
  if [[ -n "$due" && "$SHOW_DUE" == "yes" ]]; then
    due_label="$("$CURRENT_DIR/format_due.sh" "$due" || true)"
  fi
fi

# ---------------------------------------------------------------------------
# Assemble text
# ---------------------------------------------------------------------------
if [[ -n "$TEXT_OVERRIDE" && "$TEXT_OVERRIDE" != " " ]]; then
  # Support simple tokens in override
  text="$TEXT_OVERRIDE"
  text="${text//\{project\}/$project}"
  text="${text//\{name\}/$description}"
  text="${text//\{due\}/$due_label}"
else
  parts=()

  if [[ "$SHOW_PROJECT" == "yes" && -n "$project" ]]; then
    parts+=("${PROJECT_ICON}${project}")
  fi

  if [[ "$SHOW_NAME" == "yes" && -n "$description" ]]; then
    parts+=("${NAME_ICON}${description}")
  fi

  if [[ "$SHOW_DUE" == "yes" && -n "$due_label" ]]; then
    parts+=("${DUE_ICON}${due_label}")
  fi

  if (( ${#parts[@]} == 0 )); then
    exit 0
  fi

  text=""
  for i in "${!parts[@]}"; do
    if (( i > 0 )); then
      text+="$SEPARATOR"
    fi
    text+="${parts[$i]}"
  done
fi

# Trim trailing/leading spaces for cleanliness, keep a leading pad for module look
text="$(printf '%s' "$text" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
if [[ -z "$text" ]]; then
  exit 0
fi

# ---------------------------------------------------------------------------
# Build Catppuccin-compatible module string
# Mirrors utils/status_module.conf structure so it blends with other modules.
# ---------------------------------------------------------------------------
connect_style=""
if [[ "$CONNECT_SEP" != "yes" ]]; then
  connect_style="#[bg=default]"
fi

# left sep (fg=icon_bg) + icon (fg=icon_fg,bg=icon_bg) + middle + text + right sep
printf '%s' "${connect_style}#[fg=${ICON_BG}]${LEFT_SEP}"
printf '%s' "#[fg=${ICON_FG},bg=${ICON_BG}]${ICON}"
printf '%s' "${MIDDLE_SEP}"
printf '%s' "#[fg=${TEXT_FG},bg=${TEXT_BG}] ${text} "
printf '%s' "#[fg=${TEXT_BG}]${connect_style}${RIGHT_SEP}"
