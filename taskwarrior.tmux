#!/usr/bin/env bash
# tmux-catppuccin-taskwarrior
# TPM entrypoint — registers a Catppuccin-styled Taskwarrior status module.
#
# Usage in tmux.conf (after catppuccin is loaded):
#   set -ag status-right "#{E:@catppuccin_status_task}"
#   set -g @plugin 'your-name/tmux-catppuccin-taskwarrior'
#
# Or with manual path:
#   run-shell ~/.tmux/plugins/tmux-catppuccin-taskwarrior/taskwarrior.tmux

set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/helpers.sh
source "$CURRENT_DIR/scripts/helpers.sh"

MODULE_NAME="task"

# ---------------------------------------------------------------------------
# Default options (only set if the user has not already configured them)
# set -ogq  => set if option is globally unset
# ---------------------------------------------------------------------------
set_default() {
  local option="$1"
  local value="$2"
  # -o: do not overwrite existing; -g: global; -q: quiet
  tmux set-option -ogq "$option" "$value"
}

# Module look
set_default "@catppuccin_task_icon" "󰄴 "
set_default "@catppuccin_task_color" "#{@thm_peach}"
set_default "@catppuccin_task_separator" " • "

# Per-field icons (empty by default except due)
set_default "@catppuccin_task_project_icon" ""
set_default "@catppuccin_task_name_icon" ""
set_default "@catppuccin_task_due_icon" "󰥔 "

# Field visibility
set_default "@catppuccin_task_show_project" "yes"
set_default "@catppuccin_task_show_name" "yes"
set_default "@catppuccin_task_show_due" "yes"

# Caching
set_default "@taskwarrior_cache_ttl" "15"
set_default "@taskwarrior_cache_file" "${TMPDIR:-/tmp}/tmux-catppuccin-taskwarrior-${UID:-$(id -u)}.cache"

# ---------------------------------------------------------------------------
# Register @catppuccin_status_task
#
# We intentionally set the fully-rendered module option ourselves instead of
# sourcing Catppuccin's status_module.conf. That lets us hide the entire
# segment (icon + separators + text) when there is no active task — which the
# stock status_module loader cannot do cleanly.
#
# Colors, separators, and connect style are still read live from Catppuccin's
# @thm_* / @catppuccin_status_* options inside scripts/task_module.sh.
# ---------------------------------------------------------------------------
MODULE_CMD="#(${CURRENT_DIR}/scripts/task_module.sh)"

# Expose under the Catppuccin naming convention users expect
set_tmux_option "@catppuccin_status_${MODULE_NAME}" "$MODULE_CMD"

# Also expose a short alias for non-Catppuccin status lines
set_tmux_option "@taskwarrior_status" "$MODULE_CMD"

# Interpolation helpers (tmux-cpu style) for advanced users
# #{taskwarrior_status} in status-left/right is rewritten to the command.
do_interpolation() {
  local value="$1"
  local from="#{taskwarrior_status}"
  local to="$MODULE_CMD"
  echo "${value//${from}/${to}}"
}

update_option() {
  local option="$1"
  local value interpolated
  value="$(get_tmux_option "$option" "")"
  [[ -z "$value" ]] && return
  # Only rewrite if the placeholder is present
  if [[ "$value" == *'#{taskwarrior_status}'* ]]; then
    interpolated="$(do_interpolation "$value")"
    set_tmux_option "$option" "$interpolated"
  fi
}

update_option "status-right"
update_option "status-left"
