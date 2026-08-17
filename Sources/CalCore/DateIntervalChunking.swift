import Foundation

public enum DateIntervalChunking {
  /// EventKit rejects (or silently truncates) event predicates spanning more
  /// than about four years, so long ranges are queried in pieces.
  public static let maxSpan: TimeInterval = 3 * 365 * 86_400

  public static func chunks(of interval: DateInterval, maxSpan: TimeInterval = maxSpan) -> [DateInterval] {
    guard maxSpan > 0, interval.duration > 0 else { return [interval] }
    guard interval.duration > maxSpan else { return [interval] }

    var result: [DateInterval] = []
    var cursor = interval.start
    while cursor < interval.end {
      let next = min(cursor.addingTimeInterval(maxSpan), interval.end)
      result.append(DateInterval(start: cursor, end: next))
      cursor = next
    }
    return result
  }
}
