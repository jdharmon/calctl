import Foundation

public enum IDResolver {
  public static let minimumPrefixLength = 4

  /// Resolves display indexes (`1`, `2`, …) and event ID prefixes against a
  /// listing. Indexes are 1-based over `numericFrom` when supplied, which lets
  /// commands match the numbering the user actually saw.
  public static func resolve(
    _ inputs: [String],
    from events: [EventItem],
    numericFrom numericEvents: [EventItem]? = nil
  ) throws -> [EventItem] {
    let sorted = EventFiltering.sort(events)
    let numericSorted = EventFiltering.sort(numericEvents ?? events)
    var resolved: [EventItem] = []

    for input in inputs {
      let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
      if let index = Int(trimmed) {
        let offset = index - 1
        guard offset >= 0, offset < numericSorted.count else {
          throw CalCoreError.invalidIdentifier(trimmed)
        }
        resolved.append(numericSorted[offset])
        continue
      }

      if trimmed.count < minimumPrefixLength {
        throw CalCoreError.invalidIdentifier(trimmed)
      }

      let matches = sorted.filter { $0.id.lowercased().hasPrefix(trimmed.lowercased()) }
      if matches.isEmpty {
        throw CalCoreError.eventNotFound(trimmed)
      }
      // Every occurrence of a recurring event shares one identifier, so a
      // prefix that resolves to a single series is not ambiguous.
      let distinctIDs = Set(matches.map(\.id))
      if distinctIDs.count > 1 {
        throw CalCoreError.ambiguousIdentifier(trimmed, matches: distinctIDs.sorted())
      }
      guard let match = matches.first else {
        throw CalCoreError.eventNotFound(trimmed)
      }
      resolved.append(match)
    }

    return resolved
  }
}
