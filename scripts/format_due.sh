#!/usr/bin/env bash
# Convert a Taskwarrior due timestamp into a short relative label.
# Input: ISO-like strings such as 20260731T000000Z or 20260731T000000
# Output examples: overdue | today | tomorrow | in 2 days | in 1 week | Jul 31
#
# Prints nothing if input is empty.

set -euo pipefail

due_raw="${1:-}"
if [[ -z "$due_raw" ]]; then
  exit 0
fi

# Normalize to YYYYMMDD
due_day="$(printf '%s' "$due_raw" | sed -E 's/[^0-9].*//; s/^([0-9]{8}).*/\1/')"
if [[ ! "$due_day" =~ ^[0-9]{8}$ ]]; then
  exit 0
fi

due_y="${due_day:0:4}"
due_m="${due_day:4:2}"
due_d="${due_day:6:2}"

# Epoch helpers (GNU date first, BSD date fallback)
epoch_for_ymd() {
  local y="$1" m="$2" d="$3"
  if date -u -d "${y}-${m}-${d}" +%s >/dev/null 2>&1; then
    date -u -d "${y}-${m}-${d}" +%s
  elif date -u -j -f "%Y-%m-%d" "${y}-${m}-${d}" +%s >/dev/null 2>&1; then
    date -u -j -f "%Y-%m-%d" "${y}-${m}-${d}" +%s
  else
    # Python fallback
    python3 -c "import datetime; print(int(datetime.datetime(${y},${m},${d}, tzinfo=datetime.timezone.utc).timestamp()))" 2>/dev/null
  fi
}

today_ymd() {
  if date -u +%Y%m%d >/dev/null 2>&1; then
    date -u +%Y%m%d
  else
    date -u +%Y%m%d
  fi
}

today="$(today_ymd)"
today_y="${today:0:4}"
today_m="${today:4:2}"
today_d="${today:6:2}"

due_epoch="$(epoch_for_ymd "$due_y" "$due_m" "$due_d" || true)"
today_epoch="$(epoch_for_ymd "$today_y" "$today_m" "$today_d" || true)"

if [[ -z "${due_epoch:-}" || -z "${today_epoch:-}" ]]; then
  # Last-resort absolute short date
  printf '%s-%s-%s\n' "$due_y" "$due_m" "$due_d"
  exit 0
fi

diff_days=$(( (due_epoch - today_epoch) / 86400 ))

if (( diff_days < 0 )); then
  abs=$(( -diff_days ))
  if (( abs == 1 )); then
    echo "1 day overdue"
  else
    echo "${abs} days overdue"
  fi
elif (( diff_days == 0 )); then
  echo "today"
elif (( diff_days == 1 )); then
  echo "tomorrow"
elif (( diff_days < 7 )); then
  echo "in ${diff_days} days"
elif (( diff_days < 14 )); then
  echo "in 1 week"
elif (( diff_days < 30 )); then
  weeks=$(( diff_days / 7 ))
  echo "in ${weeks} weeks"
elif (( diff_days < 60 )); then
  echo "in 1 month"
else
  # Far out: short absolute
  if date -u -d "${due_y}-${due_m}-${due_d}" "+%b %-d" >/dev/null 2>&1; then
    date -u -d "${due_y}-${due_m}-${due_d}" "+%b %-d"
  elif date -u -j -f "%Y-%m-%d" "${due_y}-${due_m}-${due_d}" "+%b %d" >/dev/null 2>&1; then
    date -u -j -f "%Y-%m-%d" "${due_y}-${due_m}-${due_d}" "+%b %d" | sed 's/ 0/ /'
  else
    printf '%s-%s-%s\n' "$due_y" "$due_m" "$due_d"
  fi
fi
