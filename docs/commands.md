---
title: Commands
description: "Full calctl command and option reference."
---

Run `calctl <command> --help` for the generated version of any of this.

## Global flags

Every command accepts:

| Flag | Effect |
| --- | --- |
| `-j`, `--json` | Machine-readable JSON |
| `--plain` | Stable tab-separated lines |
| `--format <standard\|table\|plain\|json\|quiet>` | Explicit format |
| `-q`, `--quiet` | Minimal output, usually a count |
| `--no-color` | Disable colored output |
| `--no-input` | Never prompt |
| `-h`, `--help` | Command help |
| `-V`, `--version` | Print the version (root only) |

Explicit flags win over `--format`.

## Range options

`show`, `search`, `calendars`, `export`, `info`, `delete`, `link`, and `open` accept:

| Option | Effect |
| --- | --- |
| `--from <date>` | Range start; overrides the filter |
| `--to <date>` | Range end; a date-only value includes the whole day |
| `--days <n>` | Window size for `upcoming` and `past` (default 30) |

## Calendar options

| Option | Effect |
| --- | --- |
| `-c`, `--calendar`, `--cal <name>` | Select a calendar by name |
| `--calendar-id <id>` | Select a calendar by ID or ID prefix |

On `add` this chooses where the event is created; on `edit` it moves the event; elsewhere it narrows the view.

## `show`

Aliases: `agenda`, and any bare filter (`calctl today`).

```bash
calctl show [filter] [--limit <n>] [range options] [calendar options]
```

Filters: `today`, `tomorrow`, `yesterday`, `week`, `next-week`, `month`, `upcoming`, `past`, `all`, or a date.

```bash
calctl
calctl today
calctl show week
calctl show upcoming --days 7
calctl show --from 2026-01-05 --to 2026-01-09
calctl show --calendar Work --json
```

## `calendars`

Aliases: `cal`, `cals`, `list`, `ls`.

```bash
calctl calendars [name...] [--create] [--rename <new>] [--delete] [--force] [--calendar-id <id>]
```

```bash
calctl calendars
calctl calendars Work
calctl calendars Work Personal --json
calctl calendars Projects --create
calctl calendars Work --rename Office
calctl calendars Old --delete --force
```

With no name, prints every calendar with an event count for the selected window. Create, rename, and delete accept exactly one name.

## `search`

Alias: `find`.

```bash
calctl search <query> [filter] [--limit <n>] [range options] [calendar options]
```

Searches titles, notes, locations, URLs, and attendee names across a ±365-day window by default.

```bash
calctl search standup
calctl search "design review" --calendar Work
calctl search dentist upcoming --json
```

## `info`

```bash
calctl info <id> [range options] [calendar options]
```

Accepts a display index from `show`, an ID prefix (4+ characters), or a full event identifier.

## `add`

Aliases: `new`, `create`.

```bash
calctl add [title] [--title <text>] [calendar options] [timing] [content] [repeat]
```

| Option | Effect |
| --- | --- |
| `-s`, `--start`, `--at <date>` | Start (default: now) |
| `-e`, `--end <date>` | End |
| `--duration <value>` | Length; mutually exclusive with `--end` |
| `--all-day` | All-day event |
| `-l`, `--location <text>` | Location |
| `-n`, `--notes <text>` | Notes |
| `--url <url>` | URL |
| `-a`, `--availability <value>` | `busy\|free\|tentative\|unavailable` |
| `--alarm <offset\|date>` | Alarm; repeatable |
| `-r`, `--repeat <rule>` | Recurrence |
| `--repeat-days <days>` | Weekdays for the rule |
| `--repeat-until <date>` | Stop repeating after this date |
| `--repeat-count <n>` | Stop after this many occurrences |

```bash
calctl add "Standup" --start 9am --duration 15m
calctl add "Vacation" --start 2026-07-01 --end 2026-07-14 --all-day
calctl add "1:1" --start "monday 10:00" --repeat weekly --alarm 10m
```

## `edit`

```bash
calctl edit <id> [--title <text>] [--span this|future] [calendar options] [timing] [content] [repeat]
```

Adds to `add`'s options:

| Flag | Effect |
| --- | --- |
| `--no-all-day` | Convert to a timed event |
| `--clear-location` | Remove the location |
| `--clear-notes` | Remove the notes |
| `--clear-url` | Remove the URL |
| `--clear-alarms` | Remove every alarm |
| `--no-repeat` | Remove recurrence |
| `--span this\|future` | Which occurrences to change (default `this`) |

Changing only `--start` keeps the event's length. `--alarm` replaces the whole alarm set.

```bash
calctl edit 1 --title "New title"
calctl edit 4A83 --start "2026-01-05 10:00" --duration 45m
calctl edit 4A83 --calendar Personal
calctl edit 3 --clear-alarms --no-repeat --span future
```

## `delete`

Alias: `rm`.

```bash
calctl delete <id...> [--force] [--dry-run] [--span this|future] [range options] [calendar options]
```

Prompts for confirmation unless `--force` or `--no-input` is given.

## `export`

```bash
calctl export [filter] [--export-format json|csv|ics] [range options] [calendar options]
```

Defaults to JSON over the next 30 days. `--json`, `--plain`, `--format table`, and `--quiet` override `--export-format`.

```bash
calctl export month --export-format csv
calctl export --calendar Work --export-format ics > work.ics
```

## `link` and `open`

```bash
calctl link <id>
calctl open [id] [--app] [range options] [calendar options]
```

`link` prints a best-effort `ical://` deep link. `open` with an ID opens that event, `--app` opens Calendar.app, and with neither it lists upcoming events.

## `status`, `authorize`, `doctor`

```bash
calctl status
calctl authorize
calctl doctor --for-agent --json
```

`status` never prompts. `authorize` prompts only when the state is `not-determined`. `doctor` reports authorization plus what the process can actually see: calendar counts, the default calendar, and the configured sources.

## `completion`

```bash
calctl completion zsh
calctl completion bash
```

## Exit codes

`0` on success, `1` on any error. Errors go to stderr; data goes to stdout.
