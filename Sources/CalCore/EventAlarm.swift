import Foundation

/// An event alarm. Relative offsets are measured from the event start; a
/// negative offset fires before the event, which is the common case.
public enum EventAlarm: Codable, Sendable, Equatable {
  case relative(TimeInterval)
  case absolute(Date)

  public var displayString: String {
    switch self {
    case .relative(let offset):
      return Self.relativeDisplayString(offset)
    case .absolute(let date):
      return DateParsing.formatDisplay(date)
    }
  }

  static func relativeDisplayString(_ offset: TimeInterval) -> String {
    let magnitude = abs(offset)
    guard magnitude > 0 else { return "at start" }
    let suffix = offset < 0 ? "before" : "after"
    return "\(DurationFormatting.compact(magnitude)) \(suffix)"
  }
}

extension EventAlarm {
  private enum CodingKeys: String, CodingKey {
    case kind
    case offsetSeconds
    case date
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let kind = try container.decode(String.self, forKey: .kind)
    switch kind {
    case "relative":
      self = .relative(try container.decode(TimeInterval.self, forKey: .offsetSeconds))
    case "absolute":
      self = .absolute(try container.decode(Date.self, forKey: .date))
    default:
      throw DecodingError.dataCorruptedError(
        forKey: .kind, in: container, debugDescription: "Unknown alarm kind: \(kind)")
    }
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .relative(let offset):
      try container.encode("relative", forKey: .kind)
      try container.encode(offset, forKey: .offsetSeconds)
    case .absolute(let date):
      try container.encode("absolute", forKey: .kind)
      try container.encode(date, forKey: .date)
    }
  }
}
