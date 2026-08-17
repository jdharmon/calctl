import Foundation

public struct ParsedUserDate: Equatable, Sendable {
  public let date: Date
  public let isDateOnly: Bool

  public init(date: Date, isDateOnly: Bool) {
    self.date = date
    self.isDateOnly = isDateOnly
  }
}

public struct TimeOfDay: Equatable, Sendable {
  public let hour: Int
  public let minute: Int

  public init(hour: Int, minute: Int) {
    self.hour = hour
    self.minute = minute
  }
}

public enum DateParsing {
  public static func parseUserDate(
    _ input: String,
    now: Date = Date(),
    calendar: Calendar = .current
  ) -> Date? {
    parseUserDateWithMetadata(input, now: now, calendar: calendar)?.date
  }

  public static func parseUserDateWithMetadata(
    _ input: String,
    now: Date = Date(),
    calendar: Calendar = .current
  ) -> ParsedUserDate? {
    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    let lower = trimmed.lowercased()

    if let offset = parseRelativeOffset(lower, now: now) {
      return offset
    }
    if let words = parseWords(lower, now: now, calendar: calendar) {
      return words
    }
    if let time = parseTimeOfDay(lower) {
      return apply(time, to: calendar.startOfDay(for: now), calendar: calendar)
        .map { ParsedUserDate(date: $0, isDateOnly: false) }
    }
    return parseFormatted(trimmed)
  }

  public static func formatDisplay(
    _ date: Date,
    isDateOnly: Bool = false,
    calendar: Calendar = .current
  ) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale.current
    formatter.timeZone = calendar.timeZone
    formatter.dateStyle = .medium
    formatter.timeStyle = isDateOnly ? .none : .short
    return formatter.string(from: date)
  }

  public static func formatTime(_ date: Date, calendar: Calendar = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale.current
    formatter.timeZone = calendar.timeZone
    formatter.dateStyle = .none
    formatter.timeStyle = .short
    return formatter.string(from: date)
  }

  public static func formatDayHeading(_ date: Date, calendar: Calendar = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale.current
    formatter.timeZone = calendar.timeZone
    formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMy")
    return formatter.string(from: date)
  }

  public static func isoString(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.string(from: date)
  }

  public static func dateOnlyString(_ date: Date, calendar: Calendar = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = calendar.timeZone
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: date)
  }

  // MARK: - Relative offsets

  /// Parses `+2d`, `-30m`, `+1h30m` relative to `now`.
  private static func parseRelativeOffset(_ input: String, now: Date) -> ParsedUserDate? {
    guard let first = input.first, first == "+" || first == "-" else { return nil }
    guard let magnitude = DurationParsing.parse(String(input.dropFirst())) else { return nil }
    let signed = first == "-" ? -magnitude : magnitude
    return ParsedUserDate(date: now.addingTimeInterval(signed), isDateOnly: false)
  }

  // MARK: - Word forms

  private static let dayWordOffsets: [String: Int] = [
    "today": 0,
    "tod": 0,
    "tomorrow": 1,
    "tmr": 1,
    "tom": 1,
    "yesterday": -1,
    "yest": -1,
  ]

  /// Parses `now`, `today`, `tomorrow 9am`, `friday`, `next monday 14:00`.
  private static func parseWords(_ input: String, now: Date, calendar: Calendar) -> ParsedUserDate? {
    var tokens = input.split(separator: " ").map(String.init)
    guard let head = tokens.first else { return nil }

    if head == "now", tokens.count == 1 {
      return ParsedUserDate(date: now, isDateOnly: false)
    }

    var strictlyFuture = false
    if head == "next", tokens.count >= 2 {
      strictlyFuture = true
      tokens.removeFirst()
    }

    guard let dayToken = tokens.first else { return nil }
    let day: Date
    if let offset = dayWordOffsets[dayToken] {
      guard let shifted = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) else {
        return nil
      }
      day = strictlyFuture ? (calendar.date(byAdding: .day, value: 7, to: shifted) ?? shifted) : shifted
    } else if let weekday = weekday(from: dayToken) {
      day = nextDate(for: weekday, from: now, strictlyFuture: strictlyFuture, calendar: calendar)
    } else {
      return nil
    }

    let remainder = tokens.dropFirst().joined(separator: " ")
    if remainder.isEmpty {
      return ParsedUserDate(date: day, isDateOnly: true)
    }
    guard let time = parseTimeOfDay(remainder), let combined = apply(time, to: day, calendar: calendar) else {
      return nil
    }
    return ParsedUserDate(date: combined, isDateOnly: false)
  }

  private static func weekday(from token: String) -> Weekday? {
    guard token.count >= 3 else { return nil }
    return Weekday.allCases.first { $0.rawValue.hasPrefix(token) }
  }

  private static func nextDate(
    for weekday: Weekday,
    from now: Date,
    strictlyFuture: Bool,
    calendar: Calendar
  ) -> Date {
    let start = calendar.startOfDay(for: now)
    let current = calendar.component(.weekday, from: start)
    var delta = (weekday.index - current + 7) % 7
    if delta == 0 && strictlyFuture {
      delta = 7
    }
    return calendar.date(byAdding: .day, value: delta, to: start) ?? start
  }

  // MARK: - Time of day

  /// Parses `9am`, `9:30pm`, `14:00`, `14:00:00`. Requires a colon or an
  /// am/pm suffix so bare numbers are never mistaken for times.
  public static func parseTimeOfDay(_ input: String) -> TimeOfDay? {
    var text = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    text = text.replacingOccurrences(of: " ", with: "")
    guard !text.isEmpty else { return nil }

    var meridiem: String?
    for suffix in ["am", "pm"] where text.hasSuffix(suffix) {
      meridiem = suffix
      text = String(text.dropLast(2))
    }
    if text.hasSuffix(".") {
      text = String(text.dropLast())
    }
    guard !text.isEmpty else { return nil }
    guard meridiem != nil || text.contains(":") else { return nil }

    let parts = text.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
    guard parts.count <= 3 else { return nil }
    guard let hour = Int(parts[0]), parts[0].count <= 2 else { return nil }
    let minute = parts.count > 1 ? Int(parts[1]) : 0
    guard let minute, minute >= 0, minute < 60 else { return nil }
    if parts.count == 3, let second = Int(parts[2]), second < 0 || second >= 60 {
      return nil
    }

    switch meridiem {
    case "am":
      guard hour >= 1, hour <= 12 else { return nil }
      return TimeOfDay(hour: hour == 12 ? 0 : hour, minute: minute)
    case "pm":
      guard hour >= 1, hour <= 12 else { return nil }
      return TimeOfDay(hour: hour == 12 ? 12 : hour + 12, minute: minute)
    default:
      guard hour >= 0, hour <= 23 else { return nil }
      return TimeOfDay(hour: hour, minute: minute)
    }
  }

  public static func apply(_ time: TimeOfDay, to day: Date, calendar: Calendar = .current) -> Date? {
    calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: calendar.startOfDay(for: day))
  }

  // MARK: - Explicit formats

  private static func parseFormatted(_ trimmed: String) -> ParsedUserDate? {
    let iso =
      isoFormatter(withFraction: true).date(from: trimmed)
      ?? isoFormatter(withFraction: false).date(from: trimmed)
    if let iso {
      return ParsedUserDate(date: iso, isDateOnly: false)
    }

    for (formatter, isDateOnly) in dateFormatters() {
      if let date = formatter.date(from: trimmed) {
        return ParsedUserDate(date: date, isDateOnly: isDateOnly)
      }
    }

    return parseDatePlusTime(trimmed)
  }

  /// Handles `2026-01-03 9am` style inputs by parsing the day and the
  /// time-of-day separately, which `DateFormatter` does not do leniently.
  private static func parseDatePlusTime(_ trimmed: String) -> ParsedUserDate? {
    guard let separator = trimmed.lastIndex(of: " ") else { return nil }
    let head = String(trimmed[trimmed.startIndex..<separator])
    let tail = String(trimmed[trimmed.index(after: separator)...])
    guard let time = parseTimeOfDay(tail) else { return nil }

    for (formatter, isDateOnly) in dateFormatters() where isDateOnly {
      guard let day = formatter.date(from: head), let combined = apply(time, to: day) else { continue }
      return ParsedUserDate(date: combined, isDateOnly: false)
    }
    return nil
  }

  private static func isoFormatter(withFraction: Bool) -> ISO8601DateFormatter {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions =
      withFraction
      ? [.withInternetDateTime, .withFractionalSeconds]
      : [.withInternetDateTime]
    return formatter
  }

  private static func dateFormatters() -> [(DateFormatter, Bool)] {
    let formats: [(String, Bool)] = [
      ("yyyy-MM-dd'T'HH:mm:ss.SSSSSS", false),
      ("yyyy-MM-dd'T'HH:mm:ss.SSS", false),
      ("yyyy-MM-dd'T'HH:mm:ss", false),
      ("yyyy-MM-dd'T'HH:mm", false),
      ("yyyy-MM-dd HH:mm:ss", false),
      ("yyyy-MM-dd HH:mm", false),
      ("yyyy-MM-dd", true),
      ("MM/dd/yyyy HH:mm", false),
      ("MM/dd/yyyy", true),
      ("dd-MM-yyyy", true),
    ]
    return formats.map { format, isDateOnly in
      let formatter = DateFormatter()
      formatter.locale = Locale(identifier: "en_US_POSIX")
      formatter.timeZone = TimeZone.current
      formatter.dateFormat = format
      return (formatter, isDateOnly)
    }
  }
}
