import Foundation

public enum CalCoreError: LocalizedError, Sendable, Equatable {
  case accessDenied
  case writeOnlyAccess
  case calendarNotFound(String)
  case ambiguousCalendar(String, matches: [String])
  case calendarNotWritable(String)
  case eventNotFound(String)
  case ambiguousIdentifier(String, matches: [String])
  case invalidIdentifier(String)
  case invalidDate(String)
  case invalidDuration(String)
  case invalidRange(String)
  case unsupported(String)
  case operationFailed(String)

  public var errorDescription: String? {
    switch self {
    case .accessDenied:
      return [
        "Calendar access denied.",
        "Run `calctl authorize` to trigger the prompt, then allow Terminal (or calctl)",
        "in System Settings > Privacy & Security > Calendars.",
        "If no prompt appears, run `osascript -e 'tell application \"Calendar\" to get name of calendars'`",
        "once from the same terminal app.",
        "If running over SSH, grant access on the Mac that runs the command.",
      ].joined(separator: " ")
    case .writeOnlyAccess:
      return [
        "Calendar access is write-only.",
        "Switch to Full Access in System Settings > Privacy & Security > Calendars.",
      ].joined(separator: " ")
    case .calendarNotFound(let name):
      return "Calendar not found: \"\(name)\"."
    case .ambiguousCalendar(let name, let matches):
      return "Calendar \"\(name)\" matches multiple calendars: \(matches.joined(separator: ", "))."
    case .calendarNotWritable(let name):
      return "Calendar \"\(name)\" is read-only and cannot be modified."
    case .eventNotFound(let id):
      return "Event not found: \"\(id)\"."
    case .ambiguousIdentifier(let input, let matches):
      return "Identifier \"\(input)\" matches multiple events: \(matches.joined(separator: ", "))."
    case .invalidIdentifier(let input):
      return "Invalid identifier: \"\(input)\"."
    case .invalidDate(let input):
      return "Invalid date: \"\(input)\"."
    case .invalidDuration(let input):
      return "Invalid duration: \"\(input)\" (use 90, 90m, 1h, 1h30m, or 2d)."
    case .invalidRange(let message):
      return message
    case .unsupported(let message):
      return message
    case .operationFailed(let message):
      return message
    }
  }
}
