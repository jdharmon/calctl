import CalCore
import Foundation

enum OutputFormat: Equatable {
  case standard
  case table
  case plain
  case json
  case quiet
}

struct CalendarSummary: Codable, Sendable, Equatable {
  let id: String
  let title: String
  let color: String?
  let source: String?
  let type: String
  let writable: Bool
  let eventCount: Int
}

struct AuthorizationSummary: Codable, Sendable, Equatable {
  let status: String
  let authorized: Bool
}

enum OutputRenderer {
  static let timeColumnWidth = 13

  static func printJSON<T: Encodable>(_ payload: T) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
    encoder.dateEncodingStrategy = .iso8601
    do {
      let data = try encoder.encode(payload)
      if let json = String(data: data, encoding: .utf8) {
        Swift.print(json)
      }
    } catch {
      Swift.print("Failed to encode JSON: \(error)")
    }
  }

  static func printAuthorizationStatus(_ status: CalendarAuthorizationStatus, format: OutputFormat) {
    switch format {
    case .standard, .table:
      Swift.print("Calendar access: \(status.displayName)")
    case .plain:
      Swift.print(status.rawValue)
    case .json:
      printJSON(AuthorizationSummary(status: status.rawValue, authorized: status.isAuthorized))
    case .quiet:
      Swift.print(status.isAuthorized ? "1" : "0")
    }
  }

  static func printDeleteResult(_ count: Int, format: OutputFormat) {
    switch format {
    case .standard, .table:
      Swift.print("Deleted \(count) event(s)")
    case .plain:
      Swift.print("\(count)")
    case .json:
      printJSON(["deleted": count])
    case .quiet:
      break
    }
  }

  static func shortID(_ id: String) -> String {
    String(id.prefix(8))
  }

  /// Renders the time column for a listing row, e.g. `09:00-10:00` or
  /// `all-day`. A trailing `+` marks an event that ends on a later day.
  static func timeRange(for event: EventItem, calendar: Calendar = .current) -> String {
    guard !event.isAllDay else { return "all-day" }
    let start = DateParsing.formatTime(event.startDate, calendar: calendar)
    let end = DateParsing.formatTime(event.endDate, calendar: calendar)
    let sameDay = calendar.isDate(event.startDate, inSameDayAs: event.endDate)
    return "\(start)-\(end)\(sameDay ? "" : "+")"
  }

  static func pad(_ value: String, to width: Int) -> String {
    guard value.count < width else { return value }
    return value + String(repeating: " ", count: width - value.count)
  }

  static func attributes(for event: EventItem) -> String {
    var parts: [String] = []
    if let rule = event.recurrenceRule {
      parts.append("repeat=\(rule.displayString)")
    }
    if event.availability != .busy {
      parts.append(event.availability.rawValue)
    }
    if event.status == .canceled {
      parts.append("canceled")
    }
    if let location = event.location, !location.isEmpty {
      parts.append("@\(location)")
    }
    return parts.isEmpty ? "" : " " + parts.joined(separator: " ")
  }
}
