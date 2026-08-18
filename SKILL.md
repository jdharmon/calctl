---
name: apple-calendar
description: "Use calctl to inspect and manage Apple Calendar on macOS 14+, including show/calendars/add/edit/delete/status/authorize workflows, start and end times, all-day events, alarms, recurrence, attendees, and ICS export."
homepage: https://github.com/jdharmon/calctl
---

# Apple Calendar

Use `calctl` for Apple Calendar on macOS. It uses Apple's public EventKit APIs, so changes sync through the normal Calendar/iCloud path.

## Prerequisites

- macOS 14+ with Calendar.app
- `calctl` installed and available on `PATH`
- Calendar access for the terminal app that runs `calctl`
- Use `calctl status` to check permission state before mutating data

## Use This Skill When

- The user wants to manage Apple Calendar events from the terminal
- The user asks about their schedule, meetings, availability, or calendars
- The user wants events that appear on iPhone, iPad, or Mac via Apple Calendar

## Do Not Use This Skill When

- The user wants a reminder or to-do item instead of a calendar event — use `remindctl`
- The user wants a non-Calendar agent alert, cron job, or timed chatbot reminder
- The user needs to send or respond to meeting invitations, set travel time, or attach files

## Current Command Model

- `calctl` defaults to `show today`
- `show` accepts filters: `today`, `tomorrow`, `yesterday`, `week`, `next-week`, `month`, `upcoming`, `past`, `all`, or a date string
- `--from`/`--to` set an explicit range and override the filter; `--days` resizes `upcoming` and `past`
- `calendars` shows all calendars with no arguments, or events in one or more named calendars
- `add` creates an event
- `edit` updates an event by index, ID prefix, or full identifier
- `delete` removes events
- `search` searches titles, notes, locations, URLs, and attendee names
- `export` writes JSON, CSV, or ICS
- `status` reports Calendar authorization without prompting
- `authorize` requests permission when possible

## Helpful Aliases

- `agenda` maps to `show`
- `cal`, `cals`, `list`, and `ls` map to `calendars`
- `new` and `create` map to `add`
- `rm` maps to `delete`
- `find` maps to `search`

## Output And Flags

- `--json`, `-j`, `--json-output`, and `--jsonOutput` emit JSON
- `--plain` emits stable tab-separated output
- `--format table` emits tabular output
- `--quiet` emits minimal output
- `--no-color` disables colored output
- `--no-input` disables interactive prompts

Prefer `--json` when another step needs machine-readable data. JSON includes `startDate`, `endDate`, `isAllDay`, `timeZone`, `location`, `url`, `availability`, `status`, `alarms`, `recurrenceRule`, `organizer`, `attendees`, `creationDate`, `lastModifiedDate`, and `isEditable`.

## Reading Event Data

- Use `calctl today --json` or `calctl show week --json` to inspect events
- Use `calctl show --from <date> --to <date> --json` for an exact range
- Use `calctl calendars --json` to inspect calendars
- Use `calctl calendars Work Personal --json` to inspect several calendars together
- Use `calctl status --json` to inspect authorization state
- Event IDs and display indexes come from `show` output; `edit`, `delete`, `info`, and `link` accept an index, an ID prefix, or a full identifier

Indexes are numbered against the default `show` view (today). If you need to act on an event outside today, prefer an ID prefix from `--json` or `search` output over an index.

## Creating Events

`add` accepts the title as a positional argument or via `--title`, but not both.

Important options:

- `--calendar <name>` choose the target calendar
- `--start <date>` set the start (defaults to now)
- `--end <date>` or `--duration <value>` set the end — never both
- `--all-day` create an all-day event
- `--location <text>` set the location
- `--notes <text>` add notes
- `--url <url>` set the URL
- `--availability <busy|free|tentative|unavailable>` set how the event shows
- `--alarm <offset|date>` add an alarm; repeatable
- `--repeat <rule>` set recurrence, with `--repeat-days`, `--repeat-until`, `--repeat-count`

If no calendar is provided, `calctl` uses Calendar.app's default calendar. Do not assume the default is a specific calendar name. If the system has no default calendar, specify `--calendar`.

## Editing Events

`edit` can update:

- `--title`
- `--calendar` to move the event
- `--start`, `--end`, `--duration`, `--all-day`, `--no-all-day`
- `--location` or `--clear-location`
- `--notes` or `--clear-notes`
- `--url` or `--clear-url`
- `--availability`
- `--alarm` (repeatable, replaces the whole set) or `--clear-alarms`
- `--repeat` or `--no-repeat`
- `--span this|future`

Reject conflicting combinations such as `--end` with `--duration`, `--all-day` with `--no-all-day`, `--url` with `--clear-url`, `--alarm` with `--clear-alarms`, or `--repeat` with `--no-repeat`.

Use `calctl edit <id> --calendar <new-calendar>` to move an event between calendars. Do not tell the user to delete and recreate the event for a move.

Changing only `--start` keeps the event's existing length.

## Dates And Times

Accepted date inputs:

- `now`, `today`, `tomorrow`, `yesterday`
- Weekday names such as `monday` or `fri`, and `next monday` for the following week
- A day plus a time, such as `tomorrow 9am` or `wednesday 17:30`
- Bare times anchored to today, such as `14:00` or `4pm`
- Relative offsets from now, such as `+2h`, `-30m`, `+1h30m`
- `YYYY-MM-DD`, `YYYY-MM-DD HH:mm`, `MM/DD/YYYY`
- ISO 8601 with a zone, such as `2026-01-05T12:34:56Z`
- Local ISO 8601 without a zone, such as `2026-01-05T12:34:56`

Rules:

- `--start` defaults to now
- Without `--end` or `--duration`, events last one hour
- A date-only `--start` creates an all-day event unless `--duration` or a timed `--end` is given
- All-day `--end` is the last day the event covers, not the day after
- A bare `--end` time re-anchors onto the start day
- Durations accept `90` (minutes), `90m`, `1h`, `1h30m`, `1.5h`, `2d`, `1w`

If the user provides only a calendar date, prefer an all-day event instead of inventing a time. If the user gives a time but no length, let the one-hour default apply rather than guessing.

## Alarms

- `--alarm 15m` fires fifteen minutes before the start
- `--alarm +10m` fires ten minutes after the start
- `--alarm "2026-01-05 08:45"` sets an absolute alarm
- `--alarm` is repeatable; on `edit` it replaces every existing alarm
- `--clear-alarms` removes them all

## Recurrence

Supported `--repeat` values:

- `daily`, `weekly`, `biweekly`, `weekdays`, `monthly`, `yearly`
- `every N days/weeks/months/years`

Modifiers:

- `--repeat-days mon,wed,fri` needs a weekly, monthly, or yearly rule
- `--repeat-until <date>` and `--repeat-count <n>` are mutually exclusive
- Every `--repeat-*` modifier requires `--repeat`

Occurrences of a recurring event share one identifier. Use `--span this` (default) for a single occurrence and `--span future` for that occurrence and every later one. Ask the user which they want before editing or deleting a recurring event.

## Calendars

- `calctl calendars` prints all calendars with event counts for the selected window
- `calctl calendars <name...>` prints events in one or more calendars
- `calctl calendars <name> --create` creates the calendar
- `calctl calendars <name> --delete` deletes the calendar and all of its events
- `calctl calendars <name> --rename <new-name>` renames the calendar
- `calctl calendars <name> --force` skips confirmation for destructive deletion
- Create, delete, and rename accept one calendar name only

Subscribed, birthday, and some delegated calendars are read-only; `calctl` reports this as `writable: 0` and refuses writes with a clear error.

## Deletion

- `delete` requires one or more IDs or indexes
- `delete` prompts for confirmation unless `--force` or `--no-input` suppresses it
- `delete` supports `--dry-run`

## Export

- `calctl export --export-format json` (default) for structured data
- `calctl export --export-format csv` for spreadsheets
- `calctl export --export-format ics` for a calendar file other apps can import
- Export honors the same filter and `--from`/`--to` range options as `show`

## Permissions

Use `calctl status` first when permission state matters.

- `status` never prompts
- `authorize` triggers the system prompt when the state is `not-determined`
- If access is denied, direct the user to `System Settings > Privacy & Security > Calendars`
- If the prompt does not appear, the current workaround is to run:

```bash
osascript -e 'tell application "Calendar" to get name of calendars'
```

When running over SSH, grant access on the Mac that actually runs `calctl`.

## Response Discipline

- Confirm the title, calendar, start, and length before creating an event if any of them are ambiguous
- Ask which occurrences to affect before editing or deleting a recurring event
- Use the exact command syntax shown by the current implementation
- Do not assume a fixed default calendar name
- Do not promise invitations, travel time, or attachments; `calctl` intentionally stays on public EventKit APIs
- Treat `link` and `open <id>` URLs as best-effort, since the `ical://` scheme is undocumented
