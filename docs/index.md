---
title: Overview
permalink: /
description: "calctl is a fast macOS CLI for Apple Calendar, built for terminals, scripts, and agents."
---

## Try it

```bash
calctl add "Standup" --start 9am --duration 15m
calctl add "Design review" --start "2026-01-05 14:00" --end 15:30 --calendar Work
calctl add "Vacation" --start 2026-07-01 --end 2026-07-14 --all-day

calctl                      # today's events
calctl week
calctl show upcoming --days 7
calctl calendars
calctl search standup
calctl info 1
calctl doctor --for-agent
calctl export --calendar Work --export-format ics > work.ics
calctl link 1

calctl edit 1 --title "New title" --start "2026-01-05 10:00"
calctl delete 4A83 --force
```

## Why calctl

- Public EventKit APIs, so events sync through the normal Calendar/iCloud path
- Grouped, indexed output for humans; `--json`, `--plain`, and `--format table` for scripts
- Forgiving date input: `tomorrow 9am`, `next monday`, `+2h`, `14:00`, ISO 8601
- Full read and write: start/end, all-day, location, notes, URL, availability, alarms, recurrence
- Recurring events handled per occurrence or per series via `--span`
- JSON, CSV, and ICS export

## Where to go next

- [Commands](commands.md) — the full command and option reference
- [Install](install.md) — building from source
- [Permissions](permissions.md) — granting Calendar access

## Limits

`calctl` stays on public EventKit APIs. Sending or responding to invitations, travel time, suggested events, and attachments are not available. Attendees are exposed read-only. Calendar deep links use an undocumented `ical://` scheme and are best-effort.
