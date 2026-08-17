import Commander

enum CommandSignatures {
  static func runtimeOptions() -> [OptionDefinition] {
    [
      .make(
        label: "format",
        names: [.long("format")],
        help: "Output format: standard|table|plain|json|quiet",
        parsing: .singleValue
      )
    ]
  }

  static func runtimeFlags() -> [FlagDefinition] {
    [
      .make(
        label: "jsonOutput",
        names: [.short("j"), .long("json"), .aliasLong("json-output"), .aliasLong("jsonOutput")],
        help: "Emit machine-readable JSON output"
      ),
      .make(
        label: "plainOutput",
        names: [.long("plain")],
        help: "Emit stable line-based output"
      ),
      .make(
        label: "quiet",
        names: [.short("q"), .long("quiet")],
        help: "Only emit minimal output"
      ),
      .make(
        label: "noColor",
        names: [.long("no-color")],
        help: "Disable colored output"
      ),
      .make(
        label: "noInput",
        names: [.long("no-input")],
        help: "Disable interactive prompts"
      ),
    ]
  }

  /// Options shared by every command that reads a window of events.
  static func rangeOptions() -> [OptionDefinition] {
    [
      .make(label: "from", names: [.long("from")], help: "Range start (overrides the filter)", parsing: .singleValue),
      .make(label: "to", names: [.long("to")], help: "Range end (overrides the filter)", parsing: .singleValue),
      .make(
        label: "days",
        names: [.long("days")],
        help: "Window size in days for upcoming/past (default: 30)",
        parsing: .singleValue
      ),
    ]
  }

  static func calendarOptions(
    help: String = "Limit to a specific calendar",
    idHelp: String = "Select a calendar by ID or ID prefix"
  ) -> [OptionDefinition] {
    [
      .make(
        label: "calendar",
        names: [.short("c"), .long("calendar"), .aliasLong("cal")],
        help: help,
        parsing: .singleValue
      ),
      .make(
        label: "calendarID",
        names: [.long("calendar-id")],
        help: idHelp,
        parsing: .singleValue
      ),
    ]
  }

  /// Start/end/duration options shared by `add` and `edit`.
  static func timingOptions() -> [OptionDefinition] {
    [
      .make(
        label: "start",
        names: [.short("s"), .long("start"), .aliasLong("at")],
        help: "Start date/time (default: now)",
        parsing: .singleValue
      ),
      .make(label: "end", names: [.short("e"), .long("end")], help: "End date/time", parsing: .singleValue),
      .make(
        label: "duration",
        names: [.long("duration")],
        help: "Duration such as 30m, 1h, 1h30m (default: 1h)",
        parsing: .singleValue
      ),
    ]
  }

  static func recurrenceOptions() -> [OptionDefinition] {
    [
      .make(
        label: "repeat",
        names: [.short("r"), .long("repeat")],
        help: "daily|weekly|biweekly|weekdays|monthly|yearly|every N days/weeks/months/years",
        parsing: .singleValue
      ),
      .make(
        label: "repeatDays",
        names: [.long("repeat-days")],
        help: "Weekdays for a weekly repeat, e.g. mon,wed,fri",
        parsing: .singleValue
      ),
      .make(
        label: "repeatUntil",
        names: [.long("repeat-until")],
        help: "Stop repeating after this date",
        parsing: .singleValue
      ),
      .make(
        label: "repeatCount",
        names: [.long("repeat-count")],
        help: "Stop repeating after this many occurrences",
        parsing: .singleValue
      ),
    ]
  }

  /// Content options shared by `add` and `edit`.
  static func contentOptions() -> [OptionDefinition] {
    [
      .make(label: "location", names: [.short("l"), .long("location")], help: "Location", parsing: .singleValue),
      .make(label: "notes", names: [.short("n"), .long("notes")], help: "Notes", parsing: .singleValue),
      .make(label: "url", names: [.long("url")], help: "URL", parsing: .singleValue),
      .make(
        label: "availability",
        names: [.short("a"), .long("availability")],
        help: "busy|free|tentative|unavailable",
        parsing: .singleValue
      ),
      .make(
        label: "alarm",
        names: [.long("alarm")],
        help: "Alarm offset (15m, 1h) or absolute date; repeatable",
        parsing: .singleValue
      ),
    ]
  }

  static func withRuntimeFlags(_ signature: CommandSignature) -> CommandSignature {
    CommandSignature(
      arguments: signature.arguments,
      options: signature.options + runtimeOptions(),
      flags: signature.flags + runtimeFlags(),
      optionGroups: signature.optionGroups
    )
  }
}
