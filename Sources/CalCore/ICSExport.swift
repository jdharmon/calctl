import Foundation

/// Minimal RFC 5545 serializer covering the fields calctl models.
public enum ICSExport {
  public static let productID = "-//calctl//EN"

  public static func render(_ events: [EventItem], now: Date = Date(), calendar: Calendar = .current) -> String {
    var lines: [String] = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:\(productID)",
      "CALSCALE:GREGORIAN",
    ]
    for event in EventFiltering.sort(events) {
      lines.append(contentsOf: vevent(event, now: now, calendar: calendar))
    }
    lines.append("END:VCALENDAR")
    return lines.flatMap { fold($0) }.joined(separator: "\r\n") + "\r\n"
  }

  static func vevent(_ event: EventItem, now: Date, calendar: Calendar) -> [String] {
    var lines = ["BEGIN:VEVENT"]
    lines.append("UID:\(event.id)")
    lines.append("DTSTAMP:\(utcTimestamp(now))")

    if event.isAllDay {
      lines.append("DTSTART;VALUE=DATE:\(dateStamp(event.startDate, calendar: calendar))")
      // RFC 5545 DTEND is exclusive; EventKit stores the last covered day.
      let exclusiveEnd = calendar.date(byAdding: .day, value: 1, to: event.endDate) ?? event.endDate
      lines.append("DTEND;VALUE=DATE:\(dateStamp(exclusiveEnd, calendar: calendar))")
    } else {
      lines.append("DTSTART:\(utcTimestamp(event.startDate))")
      lines.append("DTEND:\(utcTimestamp(event.endDate))")
    }

    lines.append("SUMMARY:\(escape(event.title))")
    if let location = event.location, !location.isEmpty {
      lines.append("LOCATION:\(escape(location))")
    }
    if let notes = event.notes, !notes.isEmpty {
      lines.append("DESCRIPTION:\(escape(notes))")
    }
    if let url = event.url {
      lines.append("URL:\(escape(url.absoluteString))")
    }
    if let rule = event.recurrenceRule {
      lines.append("RRULE:\(rrule(rule, calendar: calendar))")
    }
    lines.append("TRANSP:\(event.availability == .free ? "TRANSPARENT" : "OPAQUE")")
    if event.status != .none {
      lines.append("STATUS:\(event.status.rawValue.uppercased())")
    }
    for alarm in event.alarms {
      lines.append(contentsOf: valarm(alarm))
    }
    lines.append("END:VEVENT")
    return lines
  }

  static func valarm(_ alarm: EventAlarm) -> [String] {
    let trigger: String
    switch alarm {
    case .relative(let offset):
      trigger = "TRIGGER:\(duration(offset))"
    case .absolute(let date):
      trigger = "TRIGGER;VALUE=DATE-TIME:\(utcTimestamp(date))"
    }
    return ["BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:Reminder", trigger, "END:VALARM"]
  }

  static func rrule(_ rule: RecurrenceRule, calendar: Calendar) -> String {
    var parts = ["FREQ=\(rule.frequency.rawValue.uppercased())"]
    if rule.interval > 1 {
      parts.append("INTERVAL=\(rule.interval)")
    }
    if !rule.daysOfWeek.isEmpty {
      parts.append("BYDAY=\(rule.daysOfWeek.map { $0.shortName.prefix(2).uppercased() }.joined(separator: ","))")
    }
    switch rule.end {
    case .occurrenceCount(let count):
      parts.append("COUNT=\(count)")
    case .endDate(let date):
      parts.append("UNTIL=\(utcTimestamp(date))")
    case .none:
      break
    }
    return parts.joined(separator: ";")
  }

  /// RFC 5545 duration, e.g. `-PT15M` for fifteen minutes before.
  static func duration(_ offset: TimeInterval) -> String {
    let total = Int(abs(offset).rounded())
    let sign = offset < 0 ? "-" : ""
    guard total > 0 else { return "\(sign)PT0S" }

    let days = total / 86_400
    let hours = (total % 86_400) / 3600
    let minutes = (total % 3600) / 60
    let seconds = total % 60

    var text = "\(sign)P"
    if days > 0 { text += "\(days)D" }
    if hours > 0 || minutes > 0 || seconds > 0 {
      text += "T"
      if hours > 0 { text += "\(hours)H" }
      if minutes > 0 { text += "\(minutes)M" }
      if seconds > 0 { text += "\(seconds)S" }
    }
    return text
  }

  static func escape(_ value: String) -> String {
    value
      .replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "\r\n", with: "\\n")
      .replacingOccurrences(of: "\n", with: "\\n")
      .replacingOccurrences(of: "\r", with: "\\n")
      .replacingOccurrences(of: ";", with: "\\;")
      .replacingOccurrences(of: ",", with: "\\,")
  }

  /// Content lines longer than 75 octets are folded onto continuation lines.
  static func fold(_ line: String, limit: Int = 74) -> [String] {
    guard line.count > limit else { return [line] }
    var result: [String] = []
    var remaining = Substring(line)
    var currentLimit = limit
    while remaining.count > currentLimit {
      let cut = remaining.index(remaining.startIndex, offsetBy: currentLimit)
      result.append(String(remaining[remaining.startIndex..<cut]))
      remaining = remaining[cut...]
      currentLimit = limit - 1
    }
    if !remaining.isEmpty {
      result.append(String(remaining))
    }
    return [result[0]] + result.dropFirst().map { " " + $0 }
  }

  static func utcTimestamp(_ date: Date) -> String {
    formatter(format: "yyyyMMdd'T'HHmmss'Z'", timeZone: TimeZone(identifier: "UTC")).string(from: date)
  }

  static func dateStamp(_ date: Date, calendar: Calendar) -> String {
    formatter(format: "yyyyMMdd", timeZone: calendar.timeZone).string(from: date)
  }

  private static func formatter(format: String, timeZone: TimeZone?) -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = timeZone
    formatter.dateFormat = format
    return formatter
  }
}
