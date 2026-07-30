#!/usr/bin/env bash
# Query Taskwarrior for the active task and print:
#   project<TAB>description<TAB>due_iso
# Prints nothing if there is no active task.
#
# Caching is handled by the caller (task_module.sh).

set -euo pipefail

# Prefer +ACTIVE (started tasks). Fall back to empty.
if ! command -v task >/dev/null 2>&1; then
  exit 0
fi

# Suppress taskwarrior noise; export as a JSON array.
export TASKRC="${TASKRC:-$HOME/.taskrc}"
export TASKDATA="${TASKDATA:-$HOME/.task}"

json=""
if ! json="$(task +ACTIVE export rc.json.array=on rc.verbose=nothing 2>/dev/null)"; then
  exit 0
fi

# Empty array / whitespace only
if [[ -z "${json//[[:space:]]/}" || "$json" == "[]" ]]; then
  exit 0
fi

# Parse with python if available (robust), else a minimal awk/sed path.
if command -v python3 >/dev/null 2>&1; then
  python3 - "$json" <<'PY'
import json, sys

raw = sys.argv[1]
try:
    data = json.loads(raw)
except Exception:
    sys.exit(0)

if not isinstance(data, list) or not data:
    sys.exit(0)

# Prefer highest urgency among active tasks, then first.
def urgency(t):
    try:
        return float(t.get("urgency", 0) or 0)
    except Exception:
        return 0.0

task = sorted(data, key=urgency, reverse=True)[0]
project = task.get("project") or ""
description = task.get("description") or ""
due = task.get("due") or ""

# description is required for a useful module
if not description.strip():
    sys.exit(0)

# Tabs are field separators; scrub them from values
project = project.replace("\t", " ").replace("\n", " ")
description = description.replace("\t", " ").replace("\n", " ")
due = due.replace("\t", " ").replace("\n", " ")

print(f"{project}\t{description}\t{due}")
PY
  exit $?
fi

# Minimal fallback without python: grab first object fields naively.
# Works for simple single-task exports.
project="$(printf '%s' "$json" | sed -n 's/.*"project":"\([^"]*\)".*/\1/p' | head -n1)"
description="$(printf '%s' "$json" | sed -n 's/.*"description":"\([^"]*\)".*/\1/p' | head -n1)"
due="$(printf '%s' "$json" | sed -n 's/.*"due":"\([^"]*\)".*/\1/p' | head -n1)"

if [[ -z "$description" ]]; then
  exit 0
fi

printf '%s\t%s\t%s\n' "$project" "$description" "$due"
