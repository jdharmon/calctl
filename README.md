# calctl

Fast command-line access to Apple Calendar on macOS.

`calctl` is for scripts, agents, and terminal workflows that need to read and update the same events you see in Calendar.app. It uses Apple's public EventKit APIs, so events keep syncing through the normal system/iCloud path.

It is modeled on [remindctl](https://github.com/openclaw/remindctl) and follows the same command shape, output flags, and permission model.

## Install

### From Source

```bash
pnpm install   # optional; the scripts also run with plain make
make build
# binary at ./bin/calctl
```

Copy `./bin/calctl` somewhere on your `PATH`:

```bash
cp bin/calctl /usr/local/bin/calctl
```

### As an agent skill

The repo root ships a [`SKILL.md`](SKILL.md) that teaches an agent how to drive `calctl` — the command model, date rules, recurrence spans, and the permission checks to run first. Install it globally with the openclaw CLI, pointing at your checkout:

```bash
openclaw skills install --global --as apple-calendar ~/src/calctl
```

The skill invokes `calctl` directly, so install the binary on your `PATH` first. Confirm both pieces are in place with:

```bash
calctl status
```

## Requirements

- macOS 14+ (Sonoma or later)
- Swift 6.0+ when building from source
- Full Calendar access for the terminal app that runs `calctl`

## Quick Start

```bash
calctl add "Standup" --start 9am --duration 15m
calctl add "Design review" --start "2026-01-05 14:00" --end 15:30 --calendar Work
calctl add "Vacation" --start 2026-07-01 --end 2026-07-14 --all-day
calctl add "1:1" --start "monday 10:00" --repeat weekly --alarm 10m

calctl                      # today's events
calctl week
calctl show upcoming --days 7
calctl calendars
calctl search standup
calctl info 1
calctl doctor --for-agent
calctl export --calendar Work --export-format ics > work.ics

calctl edit 1 --title "New title" --start "2026-01-05 10:00"
calctl edit 4A83 --calendar Personal
calctl delete 4A83 --force
```

Indexes such as `1` come from the default `show` listing (today). Most commands also accept an event ID prefix such as `4A83`, or a full event identifier.

## Commands

| Command | Purpose |
| --- | --- |
| `calctl` / `calctl today` | Show today's events |
| `calctl show <filter>` | Show events by filter, date, or range |
| `calctl search <query>` | Search titles, notes, locations, URLs, and attendees |
| `calctl info <id>` | Show detailed event metadata |
| `calctl calendars` | Show calendars with event counts |
| `calctl calendars <name...>` | Show events from one or more calendars |
| `calctl export` | Export events as JSON, CSV, or ICS |
| `calctl link <id>` | Print a best-effort Calendar deep link |
| `calctl open <id>` | Open an event, or Calendar.app |
| `calctl doctor` | Diagnose permissions and visibility |
| `calctl add <title>` | Create an event |
| `calctl edit <id>` | Edit an event by index or ID prefix |
| `calctl delete <id...>` | Delete events |
| `calctl status` | Show Calendar permission status |
| `calctl authorize` | Request Calendar permission when macOS allows it |

Run `calctl <command> --help` for the full option list.

Aliases: `agenda` → `show`; `cal`, `cals`, `list`, `ls` → `calendars`; `new`, `create` → `add`; `rm` → `delete`; `find` → `search`.

## Showing Events

Common filters:

```bash
calctl today
calctl tomorrow
calctl yesterday
calctl week
calctl next-week
calctl month
calctl upcoming
calctl past
calctl all
calctl 2026-01-05
```

Standard output groups events by day and numbers them for reuse:

```text
Mon, Jan 5, 2026
  [1] 09:00-09:15  Standup [Work]
  [2] all-day      Company Holiday [Home]
  [3] 14:00-15:30  Design review [Work] repeat=weekly @Room 3
```

Explicit ranges override the filter, and `--days` resizes the open-ended windows:

```bash
calctl show --from 2026-01-05 --to 2026-01-09
calctl show upcoming --days 7
calctl show past --days 90
calctl show week --calendar Work --limit 20
```

A date-only `--to` includes the whole day. Because EventKit predicates cannot span unbounded time, `all` covers ±365 days; use `--from`/`--to` to reach further, and long ranges are queried in chunks automatically.

## Calendars

```bash
calctl calendars
calctl calendars Work
calctl calendars Work Personal
calctl calendars Projects --create
calctl calendars Work --rename Office
calctl calendars Old --delete --force
calctl calendars --calendar-id 7A12
```

Mutating calendar operations accept one calendar name. Read-only views accept several.
Names resolve by exact match, then case-insensitive match, then a normalized match that ignores emoji and punctuation. If a name is ambiguous, use `--calendar-id`.

## Dates And Times

Accepted by `--start`, `--end`, `--from`, `--to`, `--repeat-until`, and date filters:

- `now`, `today`, `tomorrow`, `yesterday`
- Weekday names: `monday`, `fri`, and `next monday` for the following week
- A day plus a time: `tomorrow 9am`, `wednesday 17:30`
- Bare times, anchored to today: `14:00`, `4pm`, `9:30pm`
- Relative offsets from now: `+2h`, `-30m`, `+1h30m`
- `YYYY-MM-DD`, `YYYY-MM-DD HH:mm`, `YYYY-MM-DD 9am`, `MM/DD/YYYY`
- ISO 8601 with a zone, such as `2026-01-05T12:34:56Z`
- Local ISO 8601 without a zone, such as `2026-01-05T12:34:56`

A bare `<weekday>` means the next occurrence including today; `next <weekday>` skips to the following one.

### How start, end, and duration interact

- `--start` defaults to now.
- `--end` and `--duration` are mutually exclusive; without either, events last one hour.
- A date-only `--start` creates an all-day event unless you pass `--duration` or a timed `--end`.
- `--all-day` forces an all-day event; its `--end` is the last day the event covers, matching EventKit.
- A bare `--end` time re-anchors onto the start day, so `--start "2026-03-05 09:00" --end 17:00` ends on March 5.

Durations accept `90` (minutes), `90m`, `1h`, `1h30m`, `1.5h`, `2d`, and `1w`.

## Alarms

`--alarm` is repeatable and takes an offset before the event, `+` for after, or an absolute date:

```bash
calctl add "Flight" --start "2026-01-05 07:00" --alarm 2h --alarm 30m
calctl add "Review" --start 14:00 --alarm "2026-01-05 13:45"
calctl edit 4A83 --alarm 15m
calctl edit 4A83 --clear-alarms
```

`--alarm` on `edit` replaces the whole alarm set; `--clear-alarms` removes them all.

## Repeat

```bash
calctl add "Standup" --start "monday 9:00" --repeat weekdays
calctl add "1:1" --start "monday 10:00" --repeat weekly --repeat-days mon,thu
calctl add "Rent" --start 2026-02-01 --repeat monthly --repeat-count 12
calctl add "Review" --start 9am --repeat "every 2 weeks" --repeat-until 2026-12-31
calctl edit 4A83 --no-repeat
```

Supported values: `daily`, `weekly`, `biweekly`, `weekdays`, `monthly`, `yearly`, and `every N days/weeks/months/years`. `--repeat-days` needs a weekly, monthly, or yearly rule. `--repeat-until` and `--repeat-count` are mutually exclusive, and every `--repeat-*` modifier requires `--repeat`.

## Recurring Events

Every occurrence of a recurring event shares one identifier, so `calctl` also tracks the occurrence date behind the scenes. `edit` and `delete` take `--span`:

- `--span this` (default) affects only the selected occurrence
- `--span future` affects that occurrence and every later one

```bash
calctl edit 3 --start "10:00" --span this
calctl delete 3 --span future --force
```

## Output

Global output flags:

- `--json` emits machine-readable JSON.
- `--plain` emits stable tab-separated lines.
- `--format table` emits tabular output for scan-heavy commands.
- `--quiet` emits minimal output, usually counts or nothing.
- `--no-color` disables colored output.
- `--no-input` disables interactive prompts.

JSON includes the public EventKit metadata `calctl` models: `startDate`, `endDate`, `isAllDay`, `timeZone`, `location`, `url`, `availability`, `status`, `alarms`, `recurrenceRule`, `organizer`, `attendees`, `creationDate`, `lastModifiedDate`, and `isEditable`.

```bash
calctl today --json
calctl week --format table
calctl calendars --json
calctl status --json
```

## Export

```bash
calctl export
calctl export month --export-format csv
calctl export --calendar Work --export-format ics > work.ics
calctl export --from 2026-01-01 --to 2026-02-01 --json
```

ICS output is a minimal RFC 5545 serialization covering the fields `calctl` models, including `RRULE` and `VALARM`. CSV values that begin with `=`, `+`, `-`, or `@` are prefixed with `'` so spreadsheets do not evaluate them.

## Permissions

Check access:

```bash
calctl status
calctl doctor --for-agent
```

Request access:

```bash
calctl authorize
```

If macOS reports access as denied, enable the terminal app in:

```text
System Settings > Privacy & Security > Calendars
```

If no prompt appears, run this once from the same terminal app:

```bash
osascript -e 'tell application "Calendar" to get name of calendars'
```

When running over SSH, grant access on the Mac that actually runs `calctl`.

## EventKit Limits

`calctl` intentionally sticks to public EventKit APIs. These Calendar.app features are not exposed through EventKit today:

- Sending or responding to invitations (attendees are read-only)
- Travel time and "time to leave" alerts
- Suggested events detected from Mail
- Attachments

Calendar deep links (`link` and `open <id>`) use an undocumented `ical://` scheme and are best-effort.

## Development

```bash
make calctl ARGS="status"   # clean build + run
make check                  # strict lint + tests + 90% coverage gate
make build                  # release build into ./bin/calctl
```

`make lint` additionally needs `swiftlint` and `shellcheck`:

```bash
brew install swiftlint shellcheck
```

## License

MIT — see [LICENSE](LICENSE).
