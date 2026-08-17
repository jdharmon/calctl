import CalCore
import Commander
import Foundation

/// Resolves the identifiers users type — display indexes from `show`, event ID
/// prefixes, and full event identifiers — into concrete events.
enum EventLookup {
  /// Inputs at least this long are tried as full identifiers first, which
  /// avoids scanning a wide date range.
  static let directLookupLength = 16

  /// - Parameter scope: Limits the scan to one calendar. Commands where
  ///   `--calendar` means something else (such as `edit`, where it moves the
  ///   event) pass `nil`.
  static func resolve(
    inputs: [String],
    store: CalendarStore,
    values: ParsedValues,
    scope target: CalendarTarget?,
    now: Date = Date(),
    calendar: Calendar = .current
  ) async throws -> [EventItem] {
    guard !inputs.isEmpty else { return [] }

    var scanned: [EventItem]?
    var numeric: [EventItem]?
    var resolved: [EventItem] = []

    for input in inputs {
      let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)

      if Int(trimmed) != nil {
        let listing = try await cached(&numeric) {
          let interval = EventFiltering.interval(for: .today, now: now, calendar: calendar)
          return try await store.events(in: interval, matching: target)
        }
        resolved.append(contentsOf: try IDResolver.resolve([trimmed], from: listing))
        continue
      }

      if trimmed.count >= directLookupLength, let direct = await store.findEvent(identifier: trimmed) {
        resolved.append(direct)
        continue
      }

      let listing = try await cached(&scanned) {
        let interval = try CommandHelpers.resolveInterval(
          from: values,
          filterToken: nil,
          defaultFilter: .all,
          now: now,
          calendar: calendar
        )
        return try await store.events(in: interval, matching: target)
      }
      resolved.append(contentsOf: try IDResolver.resolve([trimmed], from: listing))
    }

    return resolved
  }

  static func resolveOne(
    input: String,
    store: CalendarStore,
    values: ParsedValues,
    scope: CalendarTarget?,
    now: Date = Date(),
    calendar: Calendar = .current
  ) async throws -> EventItem {
    let resolved = try await resolve(
      inputs: [input], store: store, values: values, scope: scope, now: now, calendar: calendar)
    guard let event = resolved.first else {
      throw CalCoreError.eventNotFound(input)
    }
    return event
  }

  private static func cached(
    _ storage: inout [EventItem]?,
    load: () async throws -> [EventItem]
  ) async throws -> [EventItem] {
    if let storage { return storage }
    let loaded = try await load()
    storage = loaded
    return loaded
  }
}
