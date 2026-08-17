import Foundation

public enum CalendarResolver {
  /// Strips case, diacritics, emoji, and punctuation so calendar names typed
  /// without decoration still match.
  public static func normalizedName(_ value: String) -> String {
    value
      .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
      .unicodeScalars
      .filter { scalar in
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber:
          return true
        default:
          return false
        }
      }
      .map(String.init)
      .joined()
      .lowercased()
  }

  public static func resolve(_ name: String, in calendars: [CalendarInfo]) throws -> CalendarInfo {
    let exactMatches = calendars.filter { $0.title == name }
    if exactMatches.count == 1, let match = exactMatches.first {
      return match
    }
    if exactMatches.count > 1 {
      throw CalCoreError.ambiguousCalendar(name, matches: exactMatches.map(summary))
    }

    let caseMatches = calendars.filter { $0.title.compare(name, options: [.caseInsensitive]) == .orderedSame }
    if caseMatches.count == 1, let match = caseMatches.first {
      return match
    }
    if caseMatches.count > 1 {
      throw CalCoreError.ambiguousCalendar(name, matches: caseMatches.map(summary))
    }

    let normalized = normalizedName(name)
    guard !normalized.isEmpty else {
      throw CalCoreError.calendarNotFound(name)
    }
    let normalizedMatches = calendars.filter {
      let title = normalizedName($0.title)
      return !title.isEmpty && title == normalized
    }
    if normalizedMatches.count == 1, let match = normalizedMatches.first {
      return match
    }
    if normalizedMatches.count > 1 {
      throw CalCoreError.ambiguousCalendar(name, matches: normalizedMatches.map(summary))
    }

    throw CalCoreError.calendarNotFound(name)
  }

  /// Read-only lookups tolerate duplicate exact names by returning all of them.
  public static func resolveForRead(_ name: String, in calendars: [CalendarInfo]) throws -> [CalendarInfo] {
    let exactMatches = calendars.filter { $0.title == name }
    if !exactMatches.isEmpty {
      return exactMatches
    }
    return [try resolve(name, in: calendars)]
  }

  public static func resolveID(_ id: String, in calendars: [CalendarInfo]) throws -> CalendarInfo {
    let matches = calendars.filter { $0.id.lowercased().hasPrefix(id.lowercased()) }
    if matches.count == 1, let match = matches.first {
      return match
    }
    if matches.count > 1 {
      throw CalCoreError.ambiguousCalendar(id, matches: matches.map(summary))
    }
    throw CalCoreError.calendarNotFound(id)
  }

  public static func resolve(_ target: CalendarTarget, in calendars: [CalendarInfo]) throws -> CalendarInfo {
    switch target {
    case .name(let name):
      return try resolve(name, in: calendars)
    case .id(let id):
      return try resolveID(id, in: calendars)
    }
  }

  private static func summary(_ calendar: CalendarInfo) -> String {
    "\(calendar.title) (\(calendar.id))"
  }
}
