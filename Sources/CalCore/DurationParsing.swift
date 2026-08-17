import Foundation

public enum DurationParsing {
  private static let unitSeconds: [Character: TimeInterval] = [
    "s": 1,
    "m": 60,
    "h": 3600,
    "d": 86_400,
    "w": 604_800,
  ]

  /// Parses a duration such as `90`, `90m`, `1h`, `1h30m`, `1.5h`, `2d`, or `1w`.
  /// A bare number is interpreted as minutes.
  public static func parse(_ input: String) -> TimeInterval? {
    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard !trimmed.isEmpty else { return nil }

    if let minutes = Double(trimmed) {
      return minutes.isFinite ? minutes * 60 : nil
    }

    var total: TimeInterval = 0
    var numberBuffer = ""
    var sawComponent = false

    for character in trimmed {
      if character.isNumber || character == "." {
        numberBuffer.append(character)
        continue
      }
      if character == " " {
        guard numberBuffer.isEmpty else { return nil }
        continue
      }
      guard let seconds = unitSeconds[character], let value = Double(numberBuffer), value.isFinite else {
        return nil
      }
      total += value * seconds
      numberBuffer = ""
      sawComponent = true
    }

    guard sawComponent, numberBuffer.isEmpty else { return nil }
    return total
  }

  /// Parses an alarm offset relative to the event start. Unsigned and `-`
  /// prefixed values fire before the event; `+` fires after.
  public static func parseAlarmOffset(_ input: String) -> TimeInterval? {
    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let first = trimmed.first else { return nil }

    let signedAfter = first == "+"
    let body = (first == "+" || first == "-") ? String(trimmed.dropFirst()) : trimmed
    guard let magnitude = parse(body), magnitude >= 0 else { return nil }
    return signedAfter ? magnitude : -magnitude
  }
}

public enum DurationFormatting {
  /// Renders a duration as `1h 30m`, `45m`, or `2d 3h`.
  public static func compact(_ seconds: TimeInterval) -> String {
    let total = Int(seconds.rounded())
    guard total > 0 else { return "0m" }

    let days = total / 86_400
    let hours = (total % 86_400) / 3600
    let minutes = (total % 3600) / 60
    let remainingSeconds = total % 60

    var parts: [String] = []
    if days > 0 { parts.append("\(days)d") }
    if hours > 0 { parts.append("\(hours)h") }
    if minutes > 0 { parts.append("\(minutes)m") }
    if parts.isEmpty && remainingSeconds > 0 { parts.append("\(remainingSeconds)s") }
    return parts.joined(separator: " ")
  }
}
