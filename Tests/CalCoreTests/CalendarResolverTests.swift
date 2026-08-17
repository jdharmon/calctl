import Foundation
import Testing

@testable import CalCore

@MainActor
struct CalendarResolverTests {
  private let calendars = [
    Fixture.calendarInfo(id: "AAAA1111", title: "Work"),
    Fixture.calendarInfo(id: "BBBB2222", title: "🏠 Home"),
    Fixture.calendarInfo(id: "CCCC3333", title: "Personal"),
  ]

  @Test("Exact names resolve first")
  func exactMatch() throws {
    #expect(try CalendarResolver.resolve("Work", in: calendars).id == "AAAA1111")
  }

  @Test("Case-insensitive names resolve")
  func caseInsensitive() throws {
    #expect(try CalendarResolver.resolve("personal", in: calendars).id == "CCCC3333")
  }

  @Test("Names normalize away emoji and punctuation")
  func normalizedMatch() throws {
    #expect(try CalendarResolver.resolve("home", in: calendars).id == "BBBB2222")
    #expect(CalendarResolver.normalizedName("🏠 Home!") == "home")
    #expect(CalendarResolver.normalizedName("🏠") == "")
  }

  @Test("Missing names throw calendarNotFound")
  func notFound() {
    #expect(throws: CalCoreError.calendarNotFound("Nope")) {
      _ = try CalendarResolver.resolve("Nope", in: calendars)
    }
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolve("🎉", in: calendars)
    }
  }

  @Test("Duplicate exact names are ambiguous for writes but readable together")
  func duplicates() throws {
    let duplicated = calendars + [Fixture.calendarInfo(id: "DDDD4444", title: "Work")]
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolve("Work", in: duplicated)
    }
    #expect(try CalendarResolver.resolveForRead("Work", in: duplicated).count == 2)
    #expect(try CalendarResolver.resolveForRead("personal", in: duplicated).count == 1)
  }

  @Test("Case-insensitive duplicates are ambiguous")
  func ambiguousCaseMatches() {
    let duplicated = calendars + [Fixture.calendarInfo(id: "DDDD4444", title: "WORK")]
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolve("work", in: duplicated)
    }
  }

  @Test("Normalized duplicates are ambiguous")
  func ambiguousNormalizedMatches() {
    // Neither title matches "home" exactly or case-insensitively, so both only
    // collide once emoji and punctuation are stripped.
    let duplicated = calendars + [Fixture.calendarInfo(id: "DDDD4444", title: "🏡 Home!")]
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolve("home", in: duplicated)
    }
  }

  @Test("IDs resolve by prefix")
  func idPrefixes() throws {
    #expect(try CalendarResolver.resolveID("BBBB", in: calendars).title == "🏠 Home")
    #expect(try CalendarResolver.resolveID("bbbb2222", in: calendars).title == "🏠 Home")
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolveID("ZZZZ", in: calendars)
    }
  }

  @Test("Ambiguous ID prefixes throw")
  func ambiguousIDPrefix() {
    let shared = [
      Fixture.calendarInfo(id: "AAAA1111", title: "One"),
      Fixture.calendarInfo(id: "AAAA2222", title: "Two"),
    ]
    #expect(throws: CalCoreError.self) {
      _ = try CalendarResolver.resolveID("AAAA", in: shared)
    }
  }

  @Test("Targets dispatch to the right resolver")
  func targets() throws {
    #expect(try CalendarResolver.resolve(.name("Work"), in: calendars).id == "AAAA1111")
    #expect(try CalendarResolver.resolve(.id("CCCC"), in: calendars).title == "Personal")
  }
}
