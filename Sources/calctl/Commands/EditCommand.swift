import CalCore
import Commander
import Foundation

enum EditCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "edit",
      abstract: "Edit a calendar event",
      discussion: """
        Use an index from the show output, an ID prefix, or a full event identifier.
        For recurring events, --span this edits only the selected occurrence and
        --span future edits it and every later occurrence.
        """,
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "id", help: "Index, ID prefix, or event identifier", isOptional: false)
          ],
          options: [
            .make(label: "title", names: [.short("t"), .long("title")], help: "New title", parsing: .singleValue),
            .make(
              label: "span",
              names: [.long("span")],
              help: "this|future (default: this)",
              parsing: .singleValue
            ),
          ]
            + CommandSignatures.calendarOptions(
              help: "Move the event to this calendar",
              idHelp: "Move the event to this calendar, by ID or ID prefix"
            )
            + CommandSignatures.timingOptions()
            + CommandSignatures.contentOptions()
            + CommandSignatures.recurrenceOptions(),
          flags: [
            .make(label: "allDay", names: [.long("all-day")], help: "Convert to an all-day event"),
            .make(label: "noAllDay", names: [.long("no-all-day")], help: "Convert to a timed event"),
            .make(label: "clearLocation", names: [.long("clear-location")], help: "Clear the location"),
            .make(label: "clearNotes", names: [.long("clear-notes")], help: "Clear the notes"),
            .make(label: "clearUrl", names: [.long("clear-url")], help: "Clear the URL"),
            .make(label: "clearAlarms", names: [.long("clear-alarms")], help: "Remove every alarm"),
            .make(label: "noRepeat", names: [.long("no-repeat")], help: "Remove recurrence"),
          ]
        )
      ),
      usageExamples: [
        "calctl edit 1 --title \"New title\"",
        "calctl edit 4A83 --start \"2026-01-05 10:00\" --duration 45m",
        "calctl edit 4A83 --calendar Personal",
        "calctl edit 2 --alarm 15m --alarm 1h",
        "calctl edit 3 --clear-alarms --no-repeat --span future",
      ]
    ) { values, runtime in
      guard let input = values.argument(0) else {
        throw ParsedValuesError.missingArgument("id")
      }

      let store = CalendarStore()
      try await store.requestAccess()
      // --calendar moves the event here, so it must not narrow the lookup.
      let event = try await EventLookup.resolveOne(input: input, store: store, values: values, scope: nil)

      let update = try buildUpdate(values: values, current: event)
      guard update.hasChanges else {
        throw CalCoreError.operationFailed("No changes specified")
      }

      let span = try CommandHelpers.parseSpan(values.option("span"))
      let updated = try await store.updateEvent(event.ref, update: update, span: span)
      OutputRenderer.printEvent(updated, format: runtime.outputFormat)
    }
  }

  static func buildUpdate(values: ParsedValues, current: EventItem) throws -> EventUpdate {
    EventUpdate(
      title: values.option("title"),
      notes: try clearable(value: values.option("notes"), clear: values.flag("clearNotes"), option: "notes"),
      url: try clearableURL(value: values.option("url"), clear: values.flag("clearUrl")),
      location: try clearable(
        value: values.option("location"), clear: values.flag("clearLocation"), option: "location"),
      timing: try EventTiming.applying(
        to: current.timing,
        start: try values.option("start").map(CommandHelpers.parseDate),
        end: try values.option("end").map(CommandHelpers.parseDate),
        duration: try values.option("duration").map(CommandHelpers.parseDuration),
        allDay: try allDayUpdate(allDay: values.flag("allDay"), noAllDay: values.flag("noAllDay"))
      ),
      availability: try values.option("availability").map(CommandHelpers.parseAvailability),
      alarms: try alarmsUpdate(values: values),
      recurrenceRule: try recurrenceUpdate(values: values),
      calendarTarget: try CommandHelpers.calendarTarget(from: values)
    )
  }

  static func allDayUpdate(allDay: Bool, noAllDay: Bool) throws -> Bool? {
    if allDay && noAllDay {
      throw CalCoreError.operationFailed("Use either --all-day or --no-all-day, not both")
    }
    if allDay { return true }
    if noAllDay { return false }
    return nil
  }

  static func clearable(value: String?, clear: Bool, option: String) throws -> String?? {
    if let value {
      if clear {
        throw CalCoreError.operationFailed("Use either --\(option) or --clear-\(option), not both")
      }
      return .some(value)
    }
    return clear ? .some(nil) : nil
  }

  static func clearableURL(value: String?, clear: Bool) throws -> URL?? {
    if let value {
      if clear {
        throw CalCoreError.operationFailed("Use either --url or --clear-url, not both")
      }
      return .some(try CommandHelpers.parseURL(value))
    }
    return clear ? .some(nil) : nil
  }

  static func alarmsUpdate(values: ParsedValues) throws -> [EventAlarm]?? {
    let alarms = values.optionValues("alarm")
    let clear = values.flag("clearAlarms")
    if !alarms.isEmpty {
      if clear {
        throw CalCoreError.operationFailed("Use either --alarm or --clear-alarms, not both")
      }
      return .some(try CommandHelpers.parseAlarms(alarms))
    }
    return clear ? .some([]) : nil
  }

  static func recurrenceUpdate(values: ParsedValues) throws -> RecurrenceRule?? {
    let rule = values.option("repeat")
    let noRepeat = values.flag("noRepeat")
    if let rule {
      if noRepeat {
        throw CalCoreError.operationFailed("Use either --repeat or --no-repeat, not both")
      }
      return .some(
        try RecurrenceParsing.parse(
          rule: rule,
          days: values.option("repeatDays"),
          until: values.option("repeatUntil"),
          count: values.option("repeatCount")
        ))
    }
    try AddCommand.validateRecurrenceModifiers(values: values, hasRule: false)
    return noRepeat ? .some(nil) : nil
  }
}
