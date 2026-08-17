import CalCore
import Commander
import Foundation

enum SearchCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "search",
      abstract: "Search event titles, notes, locations, URLs, and attendees",
      discussion: "Searches a wide window by default. Narrow it with a filter argument or --from/--to.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "query", help: "Search text", isOptional: false),
            .make(label: "filter", help: "Optional range filter", isOptional: true),
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions() + [
            .make(label: "limit", names: [.long("limit")], help: "Maximum events to show", parsing: .singleValue)
          ]
        )
      ),
      usageExamples: [
        "calctl search standup",
        "calctl search \"design review\" --calendar Work",
        "calctl search dentist upcoming --json",
      ]
    ) { values, runtime in
      guard let query = values.argument(0)?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty else {
        throw ParsedValuesError.missingArgument("query")
      }

      let target = try CommandHelpers.calendarTarget(from: values)
      let interval = try CommandHelpers.resolveInterval(
        from: values,
        filterToken: values.argument(1),
        defaultFilter: .all
      )

      let store = CalendarStore()
      try await store.requestAccess()
      let events = try await store.events(in: interval, matching: target)
      let matches = events.filter { CommandHelpers.event($0, matchesSearch: query) }
      let limited = try CommandHelpers.applyLimit(matches, limit: values.option("limit"))
      OutputRenderer.printSearchResults(limited, format: runtime.outputFormat)
    }
  }
}
