import CalCore
import Commander
import Foundation

enum ExportCommand {
  enum ExportOutput: Equatable {
    case json
    case csv
    case ics
    case rendered(OutputFormat)
  }

  static var spec: CommandSpec {
    CommandSpec(
      name: "export",
      abstract: "Export events as JSON, CSV, or ICS",
      discussion: "Exports the selected window. Defaults to the next 30 days; use a filter or --from/--to.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "filter", help: "Optional range filter", isOptional: true)
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions() + [
            .make(
              label: "exportFormat",
              names: [.long("export-format")],
              help: "Export format: json|csv|ics",
              parsing: .singleValue
            )
          ]
        )
      ),
      usageExamples: [
        "calctl export",
        "calctl export month --export-format csv",
        "calctl export --calendar Work --export-format ics > work.ics",
        "calctl export --from 2026-01-01 --to 2026-02-01 --json",
      ]
    ) { values, runtime in
      let target = try CommandHelpers.calendarTarget(from: values)
      let interval = try CommandHelpers.resolveInterval(
        from: values,
        filterToken: values.argument(0),
        defaultFilter: .upcoming
      )

      let store = CalendarStore()
      try await store.requestAccess()
      let events = EventFiltering.sort(try await store.events(in: interval, matching: target))

      switch try outputMode(exportFormat: values.option("exportFormat"), runtimeFormat: runtime.outputFormat) {
      case .json:
        OutputRenderer.printJSON(events)
      case .csv:
        printCSV(events)
      case .ics:
        Swift.print(ICSExport.render(events), terminator: "")
      case .rendered(let format):
        OutputRenderer.printEvents(events, interval: interval, format: format)
      }
    }
  }

  static func outputMode(exportFormat: String?, runtimeFormat: OutputFormat) throws -> ExportOutput {
    switch runtimeFormat {
    case .json:
      return .json
    case .plain, .table, .quiet:
      return .rendered(runtimeFormat)
    case .standard:
      switch exportFormat?.lowercased() {
      case nil, "json":
        return .json
      case "csv":
        return .csv
      case "ics", "ical", "icalendar":
        return .ics
      default:
        throw CalCoreError.operationFailed("Invalid export format: \"\(exportFormat ?? "")\" (use json|csv|ics)")
      }
    }
  }

  private static func printCSV(_ events: [EventItem]) {
    let header = [
      "id", "title", "calendar", "start", "end", "allDay", "location", "availability", "status", "notes", "url",
    ]
    let rows = events.map { event in
      [
        event.id,
        event.title,
        event.calendarName,
        DateParsing.isoString(event.startDate),
        DateParsing.isoString(event.endDate),
        event.isAllDay ? "1" : "0",
        event.location ?? "",
        event.availability.rawValue,
        event.status.rawValue,
        event.notes ?? "",
        event.url?.absoluteString ?? "",
      ]
    }
    for row in [header] + rows {
      Swift.print(row.map(csvField).joined(separator: ","))
    }
  }

  private static func csvField(_ value: String) -> String {
    let sanitized = neutralizeSpreadsheetFormula(value)
    if sanitized.contains("\"") || sanitized.contains(",") || sanitized.contains("\n") || sanitized.contains("\r") {
      return "\"\(sanitized.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
    return sanitized
  }

  /// Prevents a spreadsheet from evaluating exported text as a formula.
  static func neutralizeSpreadsheetFormula(_ value: String) -> String {
    let trimmed = value.drop { $0 == " " || $0 == "\t" || $0 == "\r" || $0 == "\n" }
    guard let first = trimmed.first, ["=", "+", "-", "@"].contains(first) else {
      return value
    }
    return "'\(value)"
  }
}
