import Foundation

public enum EventFilter: Equatable, Sendable {
  case today
  case tomorrow
  case yesterday
  case week
  case nextWeek
  case month
  case upcoming
  case past
  case all
  case date(Date)
  case range(DateInterval)
}

public struct EventDay: Sendable, Equatable {
  public let date: Date
  public let events: [EventItem]

  public init(date: Date, events: [EventItem]) {
    self.date = date
    self.events = events
  }
}

public enum EventFiltering {
  /// Default look-ahead/look-behind for the open-ended `upcoming` and `past`
  /// filters, in days.
  public static let defaultWindowDays = 30

  /// Half-width of the `all` window, in days. EventKit predicates cannot span
  /// unbounded time, so `all` is a wide but finite range.
  public static let allWindowDays = 365

  public static func parse(_ input: String, now: Date = Date(), calendar: Calendar = .current) -> EventFilter? {
    let token = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    switch token {
    case "today", "tday":
      return .today
    case "tomorrow", "tmr":
      return .tomorrow
    case "yesterday", "yest":
      return .yesterday
    case "week", "w":
      return .week
    case "next-week", "nextweek":
      return .nextWeek
    case "month", "m":
      return .month
    case "upcoming", "u", "next":
      return .upcoming
    case "past", "p":
      return .past
    case "all", "a":
      return .all
    default:
      if let date = DateParsing.parseUserDate(token, now: now, calendar: calendar) {
        return .date(date)
      }
      return nil
    }
  }

  public static func interval(
    for filter: EventFilter,
    now: Date = Date(),
    calendar: Calendar = .current,
    windowDays: Int? = nil
  ) -> DateInterval {
    let startOfToday = calendar.startOfDay(for: now)
    let window = windowDays ?? defaultWindowDays

    switch filter {
    case .today:
      return day(startOfToday, calendar: calendar)
    case .tomorrow:
      return day(calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? startOfToday, calendar: calendar)
    case .yesterday:
      return day(calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday, calendar: calendar)
    case .week:
      return calendar.dateInterval(of: .weekOfYear, for: now) ?? day(startOfToday, calendar: calendar)
    case .nextWeek:
      let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: now) ?? now
      return calendar.dateInterval(of: .weekOfYear, for: nextWeek) ?? day(startOfToday, calendar: calendar)
    case .month:
      return calendar.dateInterval(of: .month, for: now) ?? day(startOfToday, calendar: calendar)
    case .upcoming:
      let end = calendar.date(byAdding: .day, value: window, to: startOfToday) ?? startOfToday
      return DateInterval(start: now, end: max(now, end))
    case .past:
      let start = calendar.date(byAdding: .day, value: -window, to: startOfToday) ?? startOfToday
      return DateInterval(start: min(now, start), end: now)
    case .all:
      let start = calendar.date(byAdding: .day, value: -allWindowDays, to: startOfToday) ?? startOfToday
      let end = calendar.date(byAdding: .day, value: allWindowDays, to: startOfToday) ?? startOfToday
      return DateInterval(start: start, end: max(start, end))
    case .date(let date):
      return day(calendar.startOfDay(for: date), calendar: calendar)
    case .range(let interval):
      return interval
    }
  }

  /// Builds the interval for an explicit `--from` / `--to` pair.
  public static func explicitInterval(
    from: ParsedUserDate?,
    to: ParsedUserDate?,
    fallback: DateInterval,
    calendar: Calendar = .current
  ) throws -> DateInterval {
    guard from != nil || to != nil else { return fallback }

    let start = from.map { $0.isDateOnly ? calendar.startOfDay(for: $0.date) : $0.date } ?? fallback.start
    let end: Date
    if let to {
      end = to.isDateOnly ? endOfDay(to.date, calendar: calendar) : to.date
    } else {
      end = fallback.end
    }
    guard end > start else {
      throw CalCoreError.invalidRange("Range end must be after the range start")
    }
    return DateInterval(start: start, end: end)
  }

  public static func sort(_ events: [EventItem]) -> [EventItem] {
    events.sorted { lhs, rhs in
      if lhs.startDate != rhs.startDate {
        return lhs.startDate < rhs.startDate
      }
      if lhs.isAllDay != rhs.isAllDay {
        return lhs.isAllDay
      }
      if lhs.title != rhs.title {
        return lhs.title < rhs.title
      }
      return lhs.id < rhs.id
    }
  }

  /// Groups events into calendar days, repeating multi-day events on each day
  /// they cover but never outside `interval`.
  public static func groupByDay(
    _ events: [EventItem],
    interval: DateInterval,
    calendar: Calendar = .current
  ) -> [EventDay] {
    let sorted = sort(events)
    var days: [Date] = []
    var buckets: [Date: [EventItem]] = [:]

    for event in sorted {
      let firstDay = max(calendar.startOfDay(for: event.startDate), calendar.startOfDay(for: interval.start))
      let lastDay = min(calendar.startOfDay(for: lastCoveredDate(of: event)), calendar.startOfDay(for: interval.end))
      var cursor = firstDay
      while cursor <= lastDay {
        if buckets[cursor] == nil {
          buckets[cursor] = []
          days.append(cursor)
        }
        buckets[cursor]?.append(event)
        guard let next = calendar.date(byAdding: .day, value: 1, to: cursor), next > cursor else { break }
        cursor = next
      }
    }

    return days.sorted().map { EventDay(date: $0, events: buckets[$0] ?? []) }
  }

  /// The last instant an event occupies. Timed events that end exactly at
  /// midnight belong to the previous day.
  private static func lastCoveredDate(of event: EventItem) -> Date {
    guard !event.isAllDay else { return event.endDate }
    guard event.endDate > event.startDate else { return event.startDate }
    return event.endDate.addingTimeInterval(-1)
  }

  private static func day(_ startOfDay: Date, calendar: Calendar) -> DateInterval {
    let end = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay.addingTimeInterval(86_400)
    return DateInterval(start: startOfDay, end: end)
  }

  private static func endOfDay(_ date: Date, calendar: Calendar) -> Date {
    let start = calendar.startOfDay(for: date)
    return calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
  }
}
