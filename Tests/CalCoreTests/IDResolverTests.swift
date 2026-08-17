import Foundation
import Testing

@testable import CalCore

@MainActor
struct IDResolverTests {
  private let events = [
    Fixture.event(id: "AAAA1111", title: "Standup", start: "2026-01-05T09:00:00Z", end: "2026-01-05T09:15:00Z"),
    Fixture.event(id: "BBBB2222", title: "Lunch", start: "2026-01-05T12:00:00Z", end: "2026-01-05T13:00:00Z"),
    Fixture.event(id: "CCCC3333", title: "Review", start: "2026-01-05T15:00:00Z", end: "2026-01-05T16:00:00Z"),
  ]

  @Test("Indexes map to the sorted listing")
  func indexes() throws {
    #expect(try IDResolver.resolve(["1"], from: events).map(\.id) == ["AAAA1111"])
    #expect(try IDResolver.resolve(["3", "2"], from: events).map(\.id) == ["CCCC3333", "BBBB2222"])
  }

  @Test("Out-of-range indexes throw")
  func indexBounds() {
    #expect(throws: CalCoreError.self) { _ = try IDResolver.resolve(["0"], from: events) }
    #expect(throws: CalCoreError.self) { _ = try IDResolver.resolve(["9"], from: events) }
  }

  @Test("Indexes can resolve against a separate numbering source")
  func numericSource() throws {
    let numeric = [events[2]]
    #expect(try IDResolver.resolve(["1"], from: events, numericFrom: numeric).map(\.id) == ["CCCC3333"])
  }

  @Test("ID prefixes resolve case-insensitively")
  func prefixes() throws {
    #expect(try IDResolver.resolve(["bbbb"], from: events).map(\.id) == ["BBBB2222"])
    #expect(try IDResolver.resolve(["CCCC3333"], from: events).map(\.id) == ["CCCC3333"])
  }

  @Test("Short prefixes and unknown IDs are rejected")
  func invalidPrefixes() {
    #expect(throws: CalCoreError.invalidIdentifier("AB")) {
      _ = try IDResolver.resolve(["AB"], from: events)
    }
    #expect(throws: CalCoreError.eventNotFound("ZZZZ")) {
      _ = try IDResolver.resolve(["ZZZZ"], from: events)
    }
  }

  @Test("Prefixes matching two different events are ambiguous")
  func ambiguousPrefixes() {
    let shared = [
      Fixture.event(id: "SAME1111", start: "2026-01-05T09:00:00Z", end: "2026-01-05T10:00:00Z"),
      Fixture.event(id: "SAME2222", start: "2026-01-05T11:00:00Z", end: "2026-01-05T12:00:00Z"),
    ]
    #expect(throws: CalCoreError.self) {
      _ = try IDResolver.resolve(["SAME"], from: shared)
    }
  }

  @Test("Recurring occurrences share an identifier without being ambiguous")
  func recurringOccurrences() throws {
    let occurrences = [
      Fixture.event(id: "REPEAT01", start: "2026-01-05T09:00:00Z", end: "2026-01-05T09:15:00Z"),
      Fixture.event(id: "REPEAT01", start: "2026-01-06T09:00:00Z", end: "2026-01-06T09:15:00Z"),
    ]
    let resolved = try IDResolver.resolve(["REPEAT01"], from: occurrences)
    #expect(resolved.count == 1)
    #expect(resolved[0].startDate == Fixture.date("2026-01-05T09:00:00Z"))
  }

  @Test("Refs carry the occurrence date")
  func refs() {
    let event = events[0]
    #expect(event.ref == EventRef(id: "AAAA1111", occurrenceDate: event.startDate))
    #expect(EventRef(id: "X").occurrenceDate == nil)
  }
}
