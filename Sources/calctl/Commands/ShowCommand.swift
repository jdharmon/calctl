import CalCore
import Commander
import Foundation

enum ShowCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "show",
      abstract: "Show calendar events",
      discussion: """
        Filters: today, tomorrow, yesterday, week, next-week, month, upcoming, past, all, or a date string.
        Use --from/--to for an explicit range, which overrides the filter.
        """,
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(
              label: "filter",
              help: "today|tomorrow|week|next-week|month|upcoming|past|all|<date>",
              isOptional: true
            )
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions() + [
            .make(label: "limit", names: [.long("limit")], help: "Maximum events to show", parsing: .singleValue)
          ]
        )
      ),
      usageExamples: [
        "calctl",
        "calctl today",
        "calctl show week",
        "calctl show upcoming --days 7",
        "calctl show --from 2026-01-05 --to 2026-01-09",
        "calctl show --calendar Work --json",
      ]
    ) { values, runtime in
      let target = try CommandHelpers.calendarTarget(from: values)
      let interval = try CommandHelpers.resolveInterval(
        from: values,
        filterToken: values.argument(0),
        defaultFilter: .today
      )

      let store = CalendarStore()
      try await store.requestAccess()
      let events = try await store.events(in: interval, matching: target)
      let limited = try CommandHelpers.applyLimit(events, limit: values.option("limit"))
      OutputRenderer.printEvents(limited, interval: interval, format: runtime.outputFormat)
    }
  }
}
