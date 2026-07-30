# tmux-catppuccin-taskwarrior

A **TPM-compatible** tmux status-line module that shows your **active Taskwarrior task** with **Catppuccin** styling.

When a task is started (`task start`), the module displays:

```text
󰄴  my-project • Write the plugin • 󰥔 in 2 days
```

When nothing is active, the module **hides completely** (no empty pill / separators).

---

## Features

- Active task from Taskwarrior (`task +ACTIVE export`)
- Fields: **project**, **task name**, **due** (only when present)
- Relative due labels: `today`, `tomorrow`, `in 2 days`, `1 day overdue`, …
- File-backed **cache** (default 15s TTL) so status refreshes stay cheap
- Catppuccin separators / palette inheritance (`@thm_*`, status separators)
- Mocha-friendly defaults; works with any loaded Catppuccin flavor
- Overrides for icons, colors, separators, and field text
- Hides itself when there is no active task
- Clean layout: entrypoint + small focused scripts

---

## Requirements

| Dependency | Notes |
|---|---|
| tmux **3.2+** | Format / option features used by Catppuccin |
| [TPM](https://github.com/tmux-plugins/tpm) | Or manual `run-shell` |
| [catppuccin/tmux](https://github.com/catppuccin/tmux) v2.x | Theme + status chrome |
| [Taskwarrior](https://taskwarrior.org/) | `task` on `$PATH` |
| Nerd Font | For default icons (overridable) |
| python3 | Recommended for robust JSON parsing (optional fallback included) |

---

## Installation

### TPM (recommended)

Add to `~/.tmux.conf` **before** `run '.../tpm'`:

```tmux
set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'catppuccin/tmux#v2.1.3'
set -g @plugin 'YOUR_GITHUB_USER/tmux-catppuccin-taskwarrior'
```

If you installed from the zip locally:

```tmux
set -g @plugin '/path/to/tmux-catppuccin-taskwarrior'
```

Press `prefix` + `I` to install.

### Manual

```bash
git clone <repo-url> ~/.tmux/plugins/tmux-catppuccin-taskwarrior
# or unzip the release archive there
```

```tmux
run-shell ~/.tmux/plugins/tmux-catppuccin-taskwarrior/taskwarrior.tmux
```

---

## Status line setup

Load order matters. Catppuccin and this plugin must run **before** you assemble `status-right`.

```tmux
set -g @catppuccin_flavor 'mocha'

set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'catppuccin/tmux#v2.1.3'
set -g @plugin 'YOUR_GITHUB_USER/tmux-catppuccin-taskwarrior'

run '~/.tmux/plugins/tpm/tpm'

set -g status-right-length 120
set -g status-left ''
set -g status-right '#{E:@catppuccin_status_application}'
set -ag status-right '#{E:@catppuccin_status_task}'
set -ag status-right '#{E:@catppuccin_status_session}'

set -g status-interval 5
```

See [`examples/tmux.conf`](examples/tmux.conf) for a fuller snippet.

### Without Catppuccin naming

The same rendered module is also available as:

```tmux
set -ag status-right '#{E:@taskwarrior_status}'
# or, with interpolation:
set -ag status-right '#{taskwarrior_status}'
```

---

## Options

All options are set with `set -g @name 'value'`.

### Appearance

| Option | Default | Description |
|---|---|---|
| `@catppuccin_task_icon` | `󰄴 ` | Leading module icon |
| `@catppuccin_task_color` | `#{@thm_peach}` | Icon background (Catppuccin color) |
| `@catppuccin_task_separator` | ` • ` | Between project / name / due |
| `@catppuccin_task_project_icon` | _(empty)_ | Prefix before project |
| `@catppuccin_task_name_icon` | _(empty)_ | Prefix before task name |
| `@catppuccin_task_due_icon` | `󰥔 ` | Prefix before due label |

### Field visibility

| Option | Default | Description |
|---|---|---|
| `@catppuccin_task_show_project` | `yes` | Show project when present |
| `@catppuccin_task_show_name` | `yes` | Show task description |
| `@catppuccin_task_show_due` | `yes` | Show relative due when present |

### Overrides

| Option | Default | Description |
|---|---|---|
| `@catppuccin_task_text` | _(empty)_ | Full text template; tokens `{project}` `{name}` `{due}` |
| `@catppuccin_task_project_text` | _(empty)_ | Replace live project string |
| `@catppuccin_task_name_text` | _(empty)_ | Replace live task name |
| `@catppuccin_task_due_text` | _(empty)_ | Replace live due label |

Example template:

```tmux
set -g @catppuccin_task_text '{project} › {name} ({due})'
```

### Caching

| Option | Default | Description |
|---|---|---|
| `@taskwarrior_cache_ttl` | `15` | Seconds before re-querying Taskwarrior |
| `@taskwarrior_cache_file` | `/tmp/tmux-catppuccin-taskwarrior-$UID.cache` | Cache path |

`status-interval` can be lower than the cache TTL; the module still redraws, but Taskwarrior is not spawned every time.

### Advanced color hooks

These mirror Catppuccin’s per-module hooks and are read by the renderer:

| Option | Default |
|---|---|
| `@catppuccin_status_task_icon_fg` | `#{@thm_crust}` |
| `@catppuccin_status_task_text_fg` | `#{@thm_fg}` |
| `@catppuccin_status_task_text_bg` | `@catppuccin_status_module_text_bg` / `#{@thm_surface_0}` |

Status separators (`@catppuccin_status_left_separator`, `_right_separator`, `_middle_separator`, `_connect_separator`) are inherited automatically.

---

## Behavior notes

### What is an “active” task?

The module runs:

```bash
task +ACTIVE export rc.json.array=on rc.verbose=nothing
```

That is any pending task with a `start` timestamp (`task start <id>`). If several are active, the highest-`urgency` task wins.

### Due labels

| Situation | Label |
|---|---|
| Past due | `N day(s) overdue` |
| Due today | `today` |
| Due tomorrow | `tomorrow` |
| Within a week | `in N days` |
| Further out | `in N week(s)` / `in 1 month` / short date |

Due is omitted entirely when the task has no `due` attribute.

### Hide when empty

If Taskwarrior is missing, errors, or returns no active task, the script prints **nothing**. Because the module owns its own separators, the status segment vanishes instead of leaving an empty Catppuccin pill.

---

## Layout

```text
tmux-catppuccin-taskwarrior/
├── taskwarrior.tmux          # TPM entrypoint
├── scripts/
│   ├── helpers.sh            # option / color helpers
│   ├── task_query.sh         # Taskwarrior export → fields
│   ├── format_due.sh         # ISO due → relative label
│   └── task_module.sh        # cache + Catppuccin render
├── examples/
│   └── tmux.conf
├── LICENSE
└── README.md
```

---

## Troubleshooting

**Module never appears**
1. Confirm an active task: `task +ACTIVE`
2. Run the renderer by hand:
   ```bash
   ~/.tmux/plugins/tmux-catppuccin-taskwarrior/scripts/task_module.sh | cat -v
   ```
3. Ensure the plugin runs **after** Catppuccin and that `status-right` includes `#{E:@catppuccin_status_task}`.

**Icons are tofu / boxes**  
Install a Nerd Font and point your terminal at it, or override icons to plain ASCII:

```tmux
set -g @catppuccin_task_icon 'TW '
set -g @catppuccin_task_due_icon 'due '
```

**Stale task after `task start` / `task stop`**  
Lower the cache TTL or delete the cache file:

```bash
rm -f /tmp/tmux-catppuccin-taskwarrior-*.cache
```

**Colors look wrong**  
Confirm Catppuccin loaded first and `@catppuccin_flavor` is set. The module falls back to mocha peach/surface hex values if `@thm_*` options are missing.

---

## License

MIT
