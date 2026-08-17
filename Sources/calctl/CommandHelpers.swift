import CalCore
import Commander
import Foundation

enum CommandHelpers {

  // MARK: - Scalars

  static func parseDate(_ value: String) throws -> ParsedUserDate {
    guard let parsed = DateParsing.parseUserDateWithMetadata(value) else {
      throw CalCoreError.invalidDate(value)
    }
    return parsed
  }

  static func parseDuration(_ value: String) throws -> TimeInterval {
    guard let duration = DurationParsing.parse(value), duration > 0 else {
      throw CalCoreError.invalidDuration(value)
    }
    return duration
  }

  static func parseURL(_ value: String) throws -> URL {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard
      !trimmed.isEmpty,
      let url = URL(string: trimmed),
      let scheme = url.scheme,
      !scheme.isEmpty
    else {
      throw CalCoreError.operationFailed("Invalid URL: \"\(value)\" (include a scheme like https://)")
    }
    return url
  }

  static func parseAvailability(_ value: String) throws -> EventAvailability {
    guard let availability = EventAvailability(rawValue: value.lowercased()) else {
      throw CalCoreError.operationFailed(
        "Invalid availability: \"\(value)\" (use busy|free|tentative|unavailable)")
    }
    return availability
  }

  static func parseSpan(_ value: String?) throws -> EventSpan {
    guard let value else { return .thisEvent }
    switch value.lowercased() {
    case "this", "this-event", "single":
      return .thisEvent
    case "future", "future-events", "series", "all":
      return .futureEvents
    default:
      throw CalCoreError.operationFailed("Invalid span: \"\(value)\" (use this|future)")
    }
  }

  static func parseAlarms(_ values: [String]) throws -> [EventAlarm] {
    try values.map { value in
      if let offset = DurationParsing.parseAlarmOffset(value) {
        return .relative(offset)
      }
      guard let parsed = DateParsing.parseUserDateWithMetadata(value) else {
        throw CalCoreError.operationFailed(
          "Invalid alarm: \"\(value)\" (use 15m, 1h, 2d, or an absolute date)")
      }
      return .absolute(parsed.date)
    }
  }

  static func parsePositiveInt(_ value: String, option: String) throws -> Int {
    guard let parsed = Int(value), parsed > 0 else {
      throw CalCoreError.operationFailed("Invalid value for --\(option): \"\(value)\" (expected a positive number)")
    }
    return parsed
  }

  // MARK: - Calendars

  static func calendarTarget(name: String?, id: String?) throws -> CalendarTarget? {
    if let name, let id, !name.isEmpty, !id.isEmpty {
      throw CalCoreError.operationFailed("Use either --calendar or --calendar-id, not both")
    }
    if let id, !id.isEmpty {
      return .id(id)
    }
    if let name, !name.isEmpty {
      return .name(name)
    }
    return nil
  }

  static func calendarTarget(from values: ParsedValues) throws -> CalendarTarget? {
    try calendarTarget(name: values.option("calendar"), id: values.option("calendarID"))
  }

  // MARK: - Ranges

  /// Resolves the window of time a read command should query, combining the
  /// positional filter with `--from`, `--to`, and `--days`.
  static func resolveInterval(
    from values: ParsedValues,
    filterToken: String?,
    defaultFilter: EventFilter,
    now: Date = Date(),
    calendar: Calendar = .current
  ) throws -> DateInterval {
    let filter: EventFilter
    if let token = filterToken {
      guard let parsed = EventFiltering.parse(token, now: now, calendar: calendar) else {
        throw CalCoreError.operationFailed("Unknown filter: \"\(token)\"")
      }
      filter = parsed
    } else {
      filter = defaultFilter
    }

    let windowDays = try values.option("days").map { try parsePositiveInt($0, option: "days") }
    let fallback = EventFiltering.interval(for: filter, now: now, calendar: calendar, windowDays: windowDays)
    return try EventFiltering.explicitInterval(
      from: try values.option("from").map(parseDate),
      to: try values.option("to").map(parseDate),
      fallback: fallback,
      calendar: calendar
    )
  }

  // MARK: - Events

  static func resolveIdentifiers(_ inputs: [String], from events: [EventItem]) throws -> [EventItem] {
    try IDResolver.resolve(inputs, from: events)
  }

  static func event(_ event: EventItem, matchesSearch query: String) -> Bool {
    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return false }
    let haystack = [
      event.title,
      event.notes ?? "",
      event.location ?? "",
      event.url?.absoluteString ?? "",
      event.attendees.map(\.displayName).joined(separator: " "),
    ].joined(separator: "\n")
    return haystack.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
  }

  static func applyLimit(_ events: [EventItem], limit: String?) throws -> [EventItem] {
    guard let limit else { return events }
    let count = try parsePositiveInt(limit, option: "limit")
    return Array(events.prefix(count))
  }
}
