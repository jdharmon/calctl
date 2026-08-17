import Foundation

public enum RecurrenceFrequency: String, Codable, CaseIterable, Sendable {
  case daily
  case weekly
  case monthly
  case yearly
}

public enum Weekday: String, Codable, CaseIterable, Sendable {
  case sunday
  case monday
  case tuesday
  case wednesday
  case thursday
  case friday
  case saturday

  /// 1-based index matching `Calendar` weekday numbering (Sunday == 1).
  public var index: Int {
    (Self.allCases.firstIndex(of: self) ?? 0) + 1
  }

  public init?(index: Int) {
    guard index >= 1, index <= Self.allCases.count else { return nil }
    self = Self.allCases[index - 1]
  }

  public var shortName: String {
    String(rawValue.prefix(3)).uppercased()
  }
}

public enum RecurrenceEnd: Codable, Sendable, Equatable {
  case occurrenceCount(Int)
  case endDate(Date)

  public var displayString: String {
    switch self {
    case .occurrenceCount(let count):
      return "\(count) times"
    case .endDate(let date):
      return "until \(DateParsing.formatDisplay(date, isDateOnly: true))"
    }
  }
}

extension RecurrenceEnd {
  private enum CodingKeys: String, CodingKey {
    case kind
    case count
    case date
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let kind = try container.decode(String.self, forKey: .kind)
    switch kind {
    case "count":
      self = .occurrenceCount(try container.decode(Int.self, forKey: .count))
    case "date":
      self = .endDate(try container.decode(Date.self, forKey: .date))
    default:
      throw DecodingError.dataCorruptedError(
        forKey: .kind, in: container, debugDescription: "Unknown recurrence end kind: \(kind)")
    }
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .occurrenceCount(let count):
      try container.encode("count", forKey: .kind)
      try container.encode(count, forKey: .count)
    case .endDate(let date):
      try container.encode("date", forKey: .kind)
      try container.encode(date, forKey: .date)
    }
  }
}

public struct RecurrenceRule: Codable, Sendable, Equatable {
  public let frequency: RecurrenceFrequency
  public let interval: Int
  public let daysOfWeek: [Weekday]
  public let end: RecurrenceEnd?

  public init(
    frequency: RecurrenceFrequency,
    interval: Int = 1,
    daysOfWeek: [Weekday] = [],
    end: RecurrenceEnd? = nil
  ) {
    self.frequency = frequency
    self.interval = interval
    self.daysOfWeek = daysOfWeek
    self.end = end
  }

  public var displayString: String {
    var parts: [String] = [baseDisplayString]
    if !daysOfWeek.isEmpty {
      parts.append("on \(daysOfWeek.map(\.shortName).joined(separator: ","))")
    }
    if let end {
      parts.append(end.displayString)
    }
    return parts.joined(separator: " ")
  }

  private var baseDisplayString: String {
    if interval == 1 {
      return frequency.rawValue
    }
    let unit =
      switch frequency {
      case .daily: "days"
      case .weekly: "weeks"
      case .monthly: "months"
      case .yearly: "years"
      }
    return "every \(interval) \(unit)"
  }
}
