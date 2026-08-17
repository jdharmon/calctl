import Foundation

/// A resolved start/end pair for an event, including whether it is all-day.
///
/// All-day events follow EventKit's convention: `end` is the *last* day the
/// event covers, so a single-day all-day event has `start == end`.
public struct EventTiming: Sendable, Equatable {
  public static let defaultDuration: TimeInterval = 3600

  public let start: Date
  public let end: Date
  public let isAllDay: Bool

  public init(start: Date, end: Date, isAllDay: Bool) {
    self.start = start
    self.end = end
    self.isAllDay = isAllDay
  }

  public var duration: TimeInterval {
    max(0, end.timeIntervalSince(start))
  }

  /// Resolves the timing for a new event from the raw user inputs.
  public static func resolve(
    start: ParsedUserDate?,
    end: ParsedUserDate?,
    duration: TimeInterval?,
    allDay: Bool,
    now: Date = Date(),
    calendar: Calendar = .current
  ) throws -> EventTiming {
    if end != nil && duration != nil {
      throw CalCoreError.operationFailed("Use either --end or --duration, not both")
    }

    let resolvedStart = start ?? ParsedUserDate(date: now, isDateOnly: false)
    let treatAsAllDay = allDay || (resolvedStart.isDateOnly && duration == nil && (end?.isDateOnly ?? true))

    if treatAsAllDay {
      return try allDayTiming(start: resolvedStart, end: end, duration: duration, calendar: calendar)
    }

    let startDate = resolvedStart.date
    let endDate = try timedEnd(start: startDate, end: end, duration: duration, calendar: calendar)
    return EventTiming(start: startDate, end: endDate, isAllDay: false)
  }

  /// Applies partial timing edits to an existing event. Returns `nil` when the
  /// caller supplied no timing inputs at all.
  public static func applying(
    to current: EventTiming,
    start: ParsedUserDate?,
    end: ParsedUserDate?,
    duration: TimeInterval?,
    allDay: Bool?,
    calendar: Calendar = .current
  ) throws -> EventTiming? {
    if end != nil && duration != nil {
      throw CalCoreError.operationFailed("Use either --end or --duration, not both")
    }
    guard start != nil || end != nil || duration != nil || allDay != nil else { return nil }

    let becomesAllDay = allDay ?? current.isAllDay
    if becomesAllDay {
      let resolvedStart =
        start ?? ParsedUserDate(date: current.start, isDateOnly: true)
      let resolvedEnd = end ?? (start == nil ? ParsedUserDate(date: current.end, isDateOnly: true) : nil)
      return try allDayTiming(start: resolvedStart, end: resolvedEnd, duration: duration, calendar: calendar)
    }

    // Converting an all-day event to a timed one without a new start would
    // otherwise produce a zero-length event at midnight.
    let startDate = start?.date ?? current.start
    if start != nil && end == nil && duration == nil && !current.isAllDay {
      return EventTiming(start: startDate, end: startDate.addingTimeInterval(current.duration), isAllDay: false)
    }

    let fallbackDuration = current.isAllDay ? defaultDuration : current.duration
    let endDate = try timedEnd(
      start: startDate,
      end: end,
      duration: duration ?? (end == nil ? max(fallbackDuration, defaultDuration) : nil),
      calendar: calendar
    )
    return EventTiming(start: startDate, end: endDate, isAllDay: false)
  }

  private static func allDayTiming(
    start: ParsedUserDate,
    end: ParsedUserDate?,
    duration: TimeInterval?,
    calendar: Calendar
  ) throws -> EventTiming {
    let startDay = calendar.startOfDay(for: start.date)
    let endDay: Date
    if let end {
      endDay = calendar.startOfDay(for: end.date)
    } else if let duration {
      let days = max(0, Int((duration / 86_400).rounded(.down)) - 1)
      endDay = calendar.date(byAdding: .day, value: days, to: startDay) ?? startDay
    } else {
      endDay = startDay
    }
    guard endDay >= startDay else {
      throw CalCoreError.operationFailed("Event end must not be before its start")
    }
    return EventTiming(start: startDay, end: endDay, isAllDay: true)
  }

  private static func timedEnd(
    start: Date,
    end: ParsedUserDate?,
    duration: TimeInterval?,
    calendar: Calendar
  ) throws -> Date {
    if let duration {
      guard duration > 0 else {
        throw CalCoreError.operationFailed("Duration must be greater than zero")
      }
      return start.addingTimeInterval(duration)
    }

    guard let end else {
      return start.addingTimeInterval(defaultDuration)
    }

    var endDate = end.date
    // A bare time such as `--end 17:00` resolves against today, so re-anchor it
    // onto the start day when that lands before the start.
    if endDate <= start, !end.isDateOnly {
      let components = calendar.dateComponents([.hour, .minute, .second], from: endDate)
      if let reanchored = calendar.date(
        bySettingHour: components.hour ?? 0,
        minute: components.minute ?? 0,
        second: components.second ?? 0,
        of: start
      ), reanchored > start {
        endDate = reanchored
      }
    }

    guard endDate > start else {
      throw CalCoreError.operationFailed("Event end must be after its start")
    }
    return endDate
  }
}

extension EventItem {
  public var timing: EventTiming {
    EventTiming(start: startDate, end: endDate, isAllDay: isAllDay)
  }
}
