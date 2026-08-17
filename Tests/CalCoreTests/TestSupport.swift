import Foundation

@testable import CalCore

/// Fixed calendar so date math in tests never depends on the host locale.
enum Fixture {
  static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    calendar.locale = Locale(identifier: "en_US_POSIX")
    return calendar
  }

  /// 2026-01-05 is a Monday.
  static var monday: Date {
    date("2026-01-05T00:00:00Z")
  }

  static func date(_ iso: String) -> Date {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    guard let parsed = formatter.date(from: iso) else {
      fatalError("Invalid fixture date: \(iso)")
    }
    return parsed
  }

  static func event(
    id: String = "EVENT-1",
    title: String = "Standup",
    start: String = "2026-01-05T09:00:00Z",
    end: String = "2026-01-05T09:15:00Z",
    isAllDay: Bool = false,
    notes: String? = nil,
    location: String? = nil,
    url: URL? = nil,
    availability: EventAvailability = .busy,
    status: EventStatus = .none,
    recurrenceRule: RecurrenceRule? = nil,
    alarms: [EventAlarm] = [],
    attendees: [EventAttendee] = [],
    calendarName: String = "Work"
  ) -> EventItem {
    EventItem(
      id: id,
      title: title,
      notes: notes,
      url: url,
      location: location,
      startDate: date(start),
      endDate: date(end),
      isAllDay: isAllDay,
      availability: availability,
      status: status,
      isRecurring: recurrenceRule != nil,
      recurrenceRule: recurrenceRule,
      alarms: alarms,
      attendees: attendees,
      calendarID: "CAL-\(calendarName)",
      calendarName: calendarName
    )
  }

  static func calendarInfo(id: String, title: String) -> CalendarInfo {
    CalendarInfo(id: id, title: title)
  }
}
