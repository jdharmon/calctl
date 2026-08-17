import CalCore
import Foundation

enum RecurrenceParsing {
  static let weekdayNames: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday]

  /// Builds a recurrence rule from `--repeat` plus its modifier options.
  static func parse(
    rule: String,
    days: String?,
    until: String?,
    count: String?
  ) throws -> RecurrenceRule {
    let base = try parseBase(rule)
    var daysOfWeek = base.daysOfWeek
    if let days {
      daysOfWeek = try parseWeekdays(days)
    }
    if !daysOfWeek.isEmpty, base.frequency == .daily {
      throw CalCoreError.operationFailed("--repeat-days needs a weekly, monthly, or yearly --repeat value")
    }
    return RecurrenceRule(
      frequency: base.frequency,
      interval: base.interval,
      daysOfWeek: daysOfWeek,
      end: try parseEnd(until: until, count: count)
    )
  }

  static func parseBase(_ value: String) throws -> RecurrenceRule {
    let normalized = value.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    switch normalized {
    case "daily", "day":
      return RecurrenceRule(frequency: .daily)
    case "weekly", "week":
      return RecurrenceRule(frequency: .weekly)
    case "biweekly", "fortnightly":
      return RecurrenceRule(frequency: .weekly, interval: 2)
    case "weekdays", "weekday":
      return RecurrenceRule(frequency: .weekly, daysOfWeek: weekdayNames)
    case "monthly", "month":
      return RecurrenceRule(frequency: .monthly)
    case "yearly", "annually", "year":
      return RecurrenceRule(frequency: .yearly)
    default:
      return try parseCustom(normalized, original: value)
    }
  }

  static func parseWeekdays(_ value: String) throws -> [Weekday] {
    let tokens = value.split(whereSeparator: { $0 == "," || $0 == " " }).map {
      $0.lowercased().trimmingCharacters(in: .whitespaces)
    }
    guard !tokens.isEmpty else {
      throw CalCoreError.operationFailed("Invalid --repeat-days value: \"\(value)\"")
    }
    var result: [Weekday] = []
    for token in tokens {
      guard token.count >= 2, let day = Weekday.allCases.first(where: { $0.rawValue.hasPrefix(token) }) else {
        throw CalCoreError.operationFailed(
          "Invalid weekday: \"\(token)\" (use mon,tue,wed,thu,fri,sat,sun)")
      }
      if !result.contains(day) {
        result.append(day)
      }
    }
    return result
  }

  static func parseEnd(until: String?, count: String?) throws -> RecurrenceEnd? {
    if until != nil && count != nil {
      throw CalCoreError.operationFailed("Use either --repeat-until or --repeat-count, not both")
    }
    if let until {
      return .endDate(try CommandHelpers.parseDate(until).date)
    }
    if let count {
      return .occurrenceCount(try CommandHelpers.parsePositiveInt(count, option: "repeat-count"))
    }
    return nil
  }

  private static func parseCustom(_ normalized: String, original: String) throws -> RecurrenceRule {
    let parts = normalized.split(separator: " ")
    guard parts.count == 3, parts[0] == "every", let interval = Int(parts[1]), interval > 0 else {
      throw invalidRecurrence(original)
    }

    let frequency: RecurrenceFrequency
    switch parts[2] {
    case "day", "days":
      frequency = .daily
    case "week", "weeks":
      frequency = .weekly
    case "month", "months":
      frequency = .monthly
    case "year", "years":
      frequency = .yearly
    default:
      throw invalidRecurrence(original)
    }
    return RecurrenceRule(frequency: frequency, interval: interval)
  }

  private static func invalidRecurrence(_ value: String) -> CalCoreError {
    CalCoreError.operationFailed(
      """
      Invalid repeat value: "\(value)" \
      (use daily|weekly|biweekly|weekdays|monthly|yearly or "every N days/weeks/months/years")
      """
    )
  }
}
