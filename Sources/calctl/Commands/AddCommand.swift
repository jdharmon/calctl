import CalCore
import Commander
import Foundation

enum AddCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "add",
      abstract: "Add a calendar event",
      discussion: """
        Provide a title as an argument or via --title. Without --start the event begins now;
        without --end or --duration it lasts one hour. A date-only --start creates an all-day event.
        """,
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "title", help: "Event title", isOptional: true)
          ],
          options: [
            .make(label: "title", names: [.long("title")], help: "Event title", parsing: .singleValue)
          ]
            + CommandSignatures.calendarOptions(
              help: "Calendar to create the event in (default: your default calendar)",
              idHelp: "Calendar to create the event in, by ID or ID prefix"
            )
            + CommandSignatures.timingOptions()
            + CommandSignatures.contentOptions()
            + CommandSignatures.recurrenceOptions(),
          flags: [
            .make(label: "allDay", names: [.long("all-day")], help: "Create an all-day event")
          ]
        )
      ),
      usageExamples: [
        "calctl add \"Standup\" --start 9am --duration 15m",
        "calctl add \"Design review\" --start \"2026-01-05 14:00\" --end 15:30 --calendar Work",
        "calctl add \"Vacation\" --start 2026-07-01 --end 2026-07-14 --all-day",
        "calctl add \"1:1\" --start \"monday 10:00\" --repeat weekly --alarm 10m",
        "calctl add \"Gym\" --start 7am --duration 1h --repeat weekdays --availability free",
      ]
    ) { values, runtime in
      let title = try resolveTitle(values: values, runtime: runtime)

      let timing = try EventTiming.resolve(
        start: try values.option("start").map(CommandHelpers.parseDate),
        end: try values.option("end").map(CommandHelpers.parseDate),
        duration: try values.option("duration").map(CommandHelpers.parseDuration),
        allDay: values.flag("allDay")
      )

      let recurrence = try values.option("repeat").map { rule in
        try RecurrenceParsing.parse(
          rule: rule,
          days: values.option("repeatDays"),
          until: values.option("repeatUntil"),
          count: values.option("repeatCount")
        )
      }
      try validateRecurrenceModifiers(values: values, hasRule: recurrence != nil)

      let draft = EventDraft(
        title: title,
        notes: values.option("notes"),
        url: try values.option("url").map(CommandHelpers.parseURL),
        location: values.option("location"),
        timing: timing,
        availability: try values.option("availability").map(CommandHelpers.parseAvailability) ?? .busy,
        alarms: try CommandHelpers.parseAlarms(values.optionValues("alarm")),
        recurrenceRule: recurrence
      )

      let store = CalendarStore()
      try await store.requestAccess()
      let target = try await resolveTarget(values: values, store: store)
      let event = try await store.createEvent(draft, target: target)
      OutputRenderer.printEvent(event, format: runtime.outputFormat)
    }
  }

  static func validateRecurrenceModifiers(values: ParsedValues, hasRule: Bool) throws {
    guard !hasRule else { return }
    let modifiers = ["repeatDays", "repeatUntil", "repeatCount"]
    guard modifiers.allSatisfy({ values.option($0) == nil }) else {
      throw CalCoreError.operationFailed("Use --repeat with --repeat-days, --repeat-until, or --repeat-count")
    }
  }

  private static func resolveTitle(values: ParsedValues, runtime: RuntimeOptions) throws -> String {
    let titleOption = values.option("title")
    let titleArgument = values.argument(0)
    if titleOption != nil && titleArgument != nil {
      throw CalCoreError.operationFailed("Provide title either as argument or via --title")
    }

    var title = titleOption ?? titleArgument
    if title == nil {
      if runtime.noInput || !Console.isTTY {
        throw CalCoreError.operationFailed("Missing title. Provide it as an argument or via --title.")
      }
      title = Console.readLine(prompt: "Title:")?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    guard let title, !title.isEmpty else {
      throw CalCoreError.operationFailed("Missing title.")
    }
    return title
  }

  private static func resolveTarget(values: ParsedValues, store: CalendarStore) async throws -> CalendarTarget {
    if let explicit = try CommandHelpers.calendarTarget(from: values) {
      return explicit
    }
    guard let fallback = await store.defaultCalendar() else {
      throw CalCoreError.operationFailed("No default calendar found. Specify --calendar.")
    }
    return .id(fallback.id)
  }
}
