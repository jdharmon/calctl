import CalCore
import Foundation

extension OutputRenderer {

  static func printCalendars(_ summaries: [CalendarSummary], format: OutputFormat) {
    let sorted = summaries.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    switch format {
    case .standard:
      printCalendarsStandard(sorted)
    case .table:
      printCalendarsTable(sorted)
    case .plain:
      printCalendarsPlain(sorted)
    case .json:
      printJSON(sorted)
    case .quiet:
      Swift.print(sorted.count)
    }
  }

  static func printCalendar(_ summary: CalendarSummary, format: OutputFormat) {
    switch format {
    case .standard:
      Swift.print("\(summary.title) (\(summary.id))")
    case .table:
      printCalendarsTable([summary])
    case .plain:
      Swift.print(plainLine(for: summary))
    case .json:
      printJSON(summary)
    case .quiet:
      Swift.print(summary.id)
    }
  }

  private static func printCalendarsStandard(_ summaries: [CalendarSummary]) {
    guard !summaries.isEmpty else {
      Swift.print("No calendars found")
      return
    }
    for summary in summaries {
      var traits: [String] = ["\(summary.eventCount) events"]
      if !summary.writable { traits.append("read-only") }
      if let source = summary.source { traits.append(source) }
      Swift.print("\(summary.title) — \(traits.joined(separator: ", "))")
    }
  }

  private static func printCalendarsTable(_ summaries: [CalendarSummary]) {
    Swift.print(["ID", "Title", "Type", "Source", "Writable", "Events"].joined(separator: "\t"))
    for summary in summaries {
      Swift.print(
        [
          shortID(summary.id),
          summary.title,
          summary.type,
          summary.source ?? "",
          summary.writable ? "1" : "0",
          "\(summary.eventCount)",
        ].joined(separator: "\t"))
    }
  }

  private static func printCalendarsPlain(_ summaries: [CalendarSummary]) {
    for summary in summaries {
      Swift.print(plainLine(for: summary))
    }
  }

  static func plainLine(for summary: CalendarSummary) -> String {
    [
      summary.id,
      summary.title,
      summary.type,
      summary.source ?? "",
      summary.writable ? "1" : "0",
      "\(summary.eventCount)",
    ].joined(separator: "\t")
  }
}
