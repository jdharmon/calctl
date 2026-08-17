import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct CommandHelpersTests {
  private let calendar = Sample.calendar
  private var now: Date { Sample.date("2026-01-07T14:30:00Z") }

  @Test("Availability parsing accepts the documented values")
  func availability() throws {
    #expect(try CommandHelpers.parseAvailability("busy") == .busy)
    #expect(try CommandHelpers.parseAvailability("FREE") == .free)
    #expect(try CommandHelpers.parseAvailability("tentative") == .tentative)
    #expect(try CommandHelpers.parseAvailability("unavailable") == .unavailable)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseAvailability("maybe") }
  }

  @Test("Span parsing defaults to the single occurrence")
  func span() throws {
    #expect(try CommandHelpers.parseSpan(nil) == .thisEvent)
    #expect(try CommandHelpers.parseSpan("this") == .thisEvent)
    #expect(try CommandHelpers.parseSpan("single") == .thisEvent)
    #expect(try CommandHelpers.parseSpan("future") == .futureEvents)
    #expect(try CommandHelpers.parseSpan("series") == .futureEvents)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseSpan("sometimes") }
  }

  @Test("Alarms accept offsets and absolute dates")
  func alarms() throws {
    #expect(try CommandHelpers.parseAlarms(["15m", "+1h"]) == [.relative(-900), .relative(3600)])

    let absolute = try CommandHelpers.parseAlarms(["2026-01-05T08:45:00Z"])
    #expect(absolute == [.absolute(Sample.date("2026-01-05T08:45:00Z"))])

    #expect(try CommandHelpers.parseAlarms([]).isEmpty)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseAlarms(["whenever"]) }
  }

  @Test("URL parsing requires a scheme")
  func urls() throws {
    #expect(try CommandHelpers.parseURL(" https://example.com ").absoluteString == "https://example.com")
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseURL("example.com") }
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseURL("") }
  }

  @Test("Durations and positive integers validate their input")
  func numbers() throws {
    #expect(try CommandHelpers.parseDuration("90m") == 5400)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseDuration("0") }
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parseDuration("soon") }

    #expect(try CommandHelpers.parsePositiveInt("7", option: "days") == 7)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parsePositiveInt("0", option: "days") }
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.parsePositiveInt("-1", option: "days") }
  }

  @Test("Dates reject unparseable input")
  func dates() throws {
    #expect(try CommandHelpers.parseDate("2026-01-05").isDateOnly)
    #expect(throws: CalCoreError.invalidDate("nope")) { _ = try CommandHelpers.parseDate("nope") }
  }

  @Test("Calendar targets prefer the ID and reject both at once")
  func calendarTargets() throws {
    #expect(try CommandHelpers.calendarTarget(name: "Work", id: nil) == .name("Work"))
    #expect(try CommandHelpers.calendarTarget(name: nil, id: "AAAA") == .id("AAAA"))
    #expect(try CommandHelpers.calendarTarget(name: nil, id: nil) == nil)
    #expect(try CommandHelpers.calendarTarget(name: "", id: "") == nil)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.calendarTarget(name: "Work", id: "AAAA") }

    let values = Values.make(options: ["calendar": ["Work"]])
    #expect(try CommandHelpers.calendarTarget(from: values) == .name("Work"))
  }

  @Test("Intervals combine the filter with --days")
  func intervalsFromFilter() throws {
    let interval = try CommandHelpers.resolveInterval(
      from: Values.make(options: ["days": ["7"]]),
      filterToken: "upcoming",
      defaultFilter: .today,
      now: now,
      calendar: calendar
    )
    #expect(interval.start == now)
    #expect(interval.end == Sample.date("2026-01-14T00:00:00Z"))
  }

  @Test("--from and --to override the filter")
  func intervalsFromRange() throws {
    let interval = try CommandHelpers.resolveInterval(
      from: Values.make(options: ["from": ["2026-02-01"], "to": ["2026-02-03"]]),
      filterToken: "today",
      defaultFilter: .today,
      now: now,
      calendar: calendar
    )
    #expect(interval.start == Sample.date("2026-02-01T00:00:00Z"))
    #expect(interval.end == Sample.date("2026-02-04T00:00:00Z"))
  }

  @Test("Unknown filters and bad windows are rejected")
  func intervalErrors() {
    #expect(throws: CalCoreError.self) {
      _ = try CommandHelpers.resolveInterval(
        from: Values.make(), filterToken: "someday", defaultFilter: .today, now: now, calendar: calendar)
    }
    #expect(throws: CalCoreError.self) {
      _ = try CommandHelpers.resolveInterval(
        from: Values.make(options: ["days": ["-3"]]), filterToken: "upcoming", defaultFilter: .today, now: now,
        calendar: calendar)
    }
  }

  @Test("Search matches titles, notes, locations, URLs, and attendees")
  func searchMatching() {
    let event = EventItem(
      id: "A",
      title: "Design review",
      notes: "Bring the deck",
      url: URL(string: "https://example.com/agenda"),
      location: "Room 4",
      startDate: now,
      endDate: now,
      attendees: [EventAttendee(name: "Ada Lovelace", email: "ada@example.com")],
      calendarID: "C",
      calendarName: "Work"
    )

    #expect(CommandHelpers.event(event, matchesSearch: "design"))
    #expect(CommandHelpers.event(event, matchesSearch: "deck"))
    #expect(CommandHelpers.event(event, matchesSearch: "room 4"))
    #expect(CommandHelpers.event(event, matchesSearch: "agenda"))
    #expect(CommandHelpers.event(event, matchesSearch: "Lovelace"))
    #expect(!CommandHelpers.event(event, matchesSearch: "standup"))
    #expect(!CommandHelpers.event(event, matchesSearch: "  "))
  }

  @Test("Limits truncate and validate")
  func limits() throws {
    let events = [Sample.event(id: "A"), Sample.event(id: "B"), Sample.event(id: "C")]
    #expect(try CommandHelpers.applyLimit(events, limit: nil).count == 3)
    #expect(try CommandHelpers.applyLimit(events, limit: "2").map(\.id) == ["A", "B"])
    #expect(try CommandHelpers.applyLimit(events, limit: "10").count == 3)
    #expect(throws: CalCoreError.self) { _ = try CommandHelpers.applyLimit(events, limit: "0") }
  }
}
