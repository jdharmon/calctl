import CalCore
import Commander
import Foundation

enum CalendarsCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "calendars",
      abstract: "List calendars or show a calendar's events",
      discussion: """
        Without a name, shows every calendar with an event count for the selected window.
        With one or more names, shows the events in those calendars.
        Aliases: cal, cals, list, ls.
        """,
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "name", help: "Calendar name(s)", isOptional: true)
          ],
          options: CommandSignatures.rangeOptions() + [
            .make(
              label: "calendarID",
              names: [.long("calendar-id")],
              help: "Target a calendar by ID or ID prefix",
              parsing: .singleValue
            ),
            .make(
              label: "rename", names: [.short("r"), .long("rename")], help: "Rename the calendar",
              parsing: .singleValue),
          ],
          flags: [
            .make(label: "delete", names: [.short("d"), .long("delete")], help: "Delete the calendar"),
            .make(label: "create", names: [.long("create")], help: "Create the calendar if missing"),
            .make(label: "force", names: [.short("f"), .long("force")], help: "Skip confirmation prompts"),
          ]
        )
      ),
      usageExamples: [
        "calctl calendars",
        "calctl calendars Work",
        "calctl calendars Work Personal --json",
        "calctl calendars Projects --create",
        "calctl calendars Work --rename Office",
        "calctl calendars Old --delete --force",
      ]
    ) { values, runtime in
      let store = CalendarStore()
      try await store.requestAccess()

      let names = values.positional
      let calendarID = values.option("calendarID")
      let isMutation = values.flag("delete") || values.flag("create") || values.option("rename") != nil

      guard !names.isEmpty || calendarID != nil else {
        try await printSummaries(store: store, values: values, runtime: runtime)
        return
      }

      if shouldReadMultiple(names: names, calendarID: calendarID, isMutation: isMutation) {
        try await printEvents(names: names, store: store, values: values, runtime: runtime)
        return
      }

      let name = names.isEmpty ? nil : try singleName(names, forMutation: isMutation)
      let target = try CommandHelpers.calendarTarget(name: name, id: calendarID)
      try await runSingle(name: name, target: target, store: store, values: values, runtime: runtime)
    }
  }

  // MARK: - Modes

  private static func runSingle(
    name: String?,
    target: CalendarTarget?,
    store: CalendarStore,
    values: ParsedValues,
    runtime: RuntimeOptions
  ) async throws {
    if values.flag("create") {
      guard let name else { throw ParsedValuesError.missingArgument("name") }
      guard values.option("calendarID") == nil else {
        throw CalCoreError.operationFailed("Use a calendar name, not --calendar-id, with --create")
      }
      let created = try await store.createCalendar(name: name)
      printCreated(created, runtime: runtime)
      return
    }

    guard let target else { throw ParsedValuesError.missingArgument("name") }

    if values.flag("delete") {
      let title = try await store.resolveCalendar(target).title
      if !values.flag("force") && !runtime.noInput && Console.isTTY {
        guard Console.confirm("Delete calendar \"\(title)\" and all of its events?", defaultValue: false) else {
          return
        }
      }
      try await store.deleteCalendar(target: target)
      if runtime.outputFormat == .standard {
        Swift.print("Deleted calendar \"\(title)\"")
      }
      return
    }

    if let rename = values.option("rename") {
      let oldTitle = try await store.resolveCalendar(target).title
      try await store.renameCalendar(target: target, newName: rename)
      if runtime.outputFormat == .standard {
        Swift.print("Renamed calendar \"\(oldTitle)\" -> \"\(rename)\"")
      }
      return
    }

    let interval = try CommandHelpers.resolveInterval(from: values, filterToken: nil, defaultFilter: .upcoming)
    let events = try await store.events(in: interval, matching: target)
    OutputRenderer.printEvents(events, interval: interval, format: runtime.outputFormat)
  }

  private static func printEvents(
    names: [String],
    store: CalendarStore,
    values: ParsedValues,
    runtime: RuntimeOptions
  ) async throws {
    let interval = try CommandHelpers.resolveInterval(from: values, filterToken: nil, defaultFilter: .upcoming)
    var events: [EventItem] = []
    var seenNames = Set<String>()
    var seenEvents = Set<String>()
    for name in names where seenNames.insert(name).inserted {
      for event in try await store.events(in: interval, matching: .name(name))
      where seenEvents.insert("\(event.id)|\(event.startDate.timeIntervalSinceReferenceDate)").inserted {
        events.append(event)
      }
    }
    OutputRenderer.printEvents(events, interval: interval, format: runtime.outputFormat)
  }

  private static func printSummaries(
    store: CalendarStore,
    values: ParsedValues,
    runtime: RuntimeOptions
  ) async throws {
    let interval = try CommandHelpers.resolveInterval(from: values, filterToken: nil, defaultFilter: .upcoming)
    let calendars = await store.calendars()
    let events = try await store.events(in: interval, matching: nil)

    var counts: [String: Int] = [:]
    for event in events {
      counts[event.calendarID, default: 0] += 1
    }

    let summaries = calendars.map { calendar in
      CalendarSummary(
        id: calendar.id,
        title: calendar.title,
        color: calendar.color,
        source: calendar.source,
        type: calendar.type,
        writable: calendar.allowsModifications,
        eventCount: counts[calendar.id] ?? 0
      )
    }
    OutputRenderer.printCalendars(summaries, format: runtime.outputFormat)
  }

  private static func printCreated(_ calendar: CalendarInfo, runtime: RuntimeOptions) {
    let summary = CalendarSummary(
      id: calendar.id,
      title: calendar.title,
      color: calendar.color,
      source: calendar.source,
      type: calendar.type,
      writable: calendar.allowsModifications,
      eventCount: 0
    )
    if runtime.outputFormat == .standard {
      Swift.print("Created calendar \"\(calendar.title)\"")
    } else {
      OutputRenderer.printCalendar(summary, format: runtime.outputFormat)
    }
  }

  // MARK: - Argument rules

  static func singleName(_ names: [String], forMutation: Bool) throws -> String {
    guard let name = names.first else {
      throw ParsedValuesError.missingArgument("name")
    }
    if forMutation && names.count > 1 {
      throw CalCoreError.operationFailed("Only one calendar name can be used with create, delete, or rename")
    }
    return name
  }

  static func shouldReadMultiple(names: [String], calendarID: String?, isMutation: Bool) -> Bool {
    calendarID == nil && !isMutation && names.count > 1
  }
}
