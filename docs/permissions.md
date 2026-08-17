---
title: Permissions
description: "Granting calctl access to Apple Calendar on macOS."
---

macOS gates Calendar access through TCC. Permission is granted to the *application that runs* `calctl` — usually Terminal, iTerm, or your editor — not to `calctl` itself in every case.

## Check the current state

```bash
calctl status
calctl status --json
calctl doctor --for-agent
```

`status` never prompts. Possible states:

| State | Meaning |
| --- | --- |
| `full-access` | Everything works |
| `not-determined` | No decision yet; `calctl authorize` can prompt |
| `denied` | Explicitly denied; fix it in System Settings |
| `restricted` | Blocked by policy or parental controls |
| `write-only` | Can add events but not read them; `calctl` needs full access |

## Request access

```bash
calctl authorize
```

This triggers the system prompt only when the state is `not-determined`. Once a decision has been made, macOS will not prompt again.

## If access is denied

Open:

```text
System Settings > Privacy & Security > Calendars
```

Enable the terminal app you run `calctl` from. You may need to quit and reopen that app afterward.

## If no prompt ever appears

Some terminal apps never get registered with TCC until another process asks on their behalf. Run this once from the same terminal:

```bash
osascript -e 'tell application "Calendar" to get name of calendars'
```

Allow the prompt, then retry:

```bash
calctl status
```

## Over SSH

TCC decisions are made on the Mac that actually runs the command. Grant access there, at the physical machine, not on the client you are connecting from.

## Read-only calendars

Even with full access, some calendars cannot be written: subscribed calendars, the Birthdays calendar, and some delegated or shared calendars. `calctl calendars --format table` shows a `Writable` column, and writes to a read-only calendar fail with a clear error rather than silently doing nothing.

## Codesigning

`make build` signs the binary ad-hoc with the identifier `com.jdharmon.calctl`. Replacing or re-signing the binary changes its identity, which can revoke the granted permission and cause a re-prompt.
