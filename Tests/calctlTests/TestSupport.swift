import CalCore
import Commander
import Foundation

@testable import calctl

enum Values {
  static func make(
    positional: [String] = [],
    options: [String: [String]] = [:],
    flags: Set<String> = []
  ) -> ParsedValues {
    ParsedValues(positional: positional, options: options, flags: flags)
  }
}

enum Sample {
  static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    calendar.locale = Locale(identifier: "en_US_POSIX")
    return calendar
  }

  static func date(_ iso: String) -> Date {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    guard let parsed = formatter.date(from: iso) else {
      fatalError("Invalid sample date: \(iso)")
    }
    return parsed
  }

  static func event(
    id: String = "EVENT-1",
    title: String = "Standup",
    start: String = "2026-01-05T09:00:00Z",
    end: String = "2026-01-05T09:15:00Z",
    isAllDay: Bool = false,
    location: String? = nil,
    availability: EventAvailability = .busy,
    status: EventStatus = .none,
    recurrenceRule: RecurrenceRule? = nil,
    calendarName: String = "Work"
  ) -> EventItem {
    EventItem(
      id: id,
      title: title,
      location: location,
      startDate: date(start),
      endDate: date(end),
      isAllDay: isAllDay,
      availability: availability,
      status: status,
      isRecurring: recurrenceRule != nil,
      recurrenceRule: recurrenceRule,
      calendarID: "CAL-\(calendarName)",
      calendarName: calendarName
    )
  }
}
