import Foundation

/// Best-effort Calendar.app deep links. Apple does not document these URLs, so
/// they can change between macOS releases.
enum EventLinks {
  static let calendarApp = URL(string: "ical://")!

  static func eventURL(id: String, occurrenceDate: Date? = nil) -> URL {
    var path = "ical://ekevent"
    if let occurrenceDate {
      path += "/\(occurrenceComponent(occurrenceDate))"
    }
    path += "/\(encode(id))?method=show&options=more"
    return URL(string: path) ?? calendarApp
  }

  static func occurrenceComponent(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "UTC")
    formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
    return formatter.string(from: date)
  }

  private static func encode(_ value: String) -> String {
    value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
  }
}
