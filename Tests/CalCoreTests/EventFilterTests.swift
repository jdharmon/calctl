import Foundation
import Testing

@testable import CalCore

@MainActor
struct EventFilterTests {
  private let calendar = Fixture.calendar
  private var now: Date { Fixture.date("2026-01-07T14:30:00Z") }

  @Test("Filter tokens and aliases parse")
  func parsing() {
    #expect(EventFiltering.parse("today") == .today)
    #expect(EventFiltering.parse("tday") == .today)
    #expect(EventFiltering.parse("TOMORROW") == .tomorrow)
    #expect(EventFiltering.parse("yesterday") == .yesterday)
    #expect(EventFiltering.parse("week") == .week)
    #expect(EventFiltering.parse("next-week") == .nextWeek)
    #expect(EventFiltering.parse("month") == .month)
    #expect(EventFiltering.parse("upcoming") == .upcoming)
    #expect(EventFiltering.parse("past") == .past)
    #expect(EventFiltering.parse("all") == .all)
    #expect(EventFiltering.parse("gibberish") == nil)

    guard case .date = EventFiltering.parse("2026-01-05", now: now, calendar: calendar) else {
      Issue.record("Expected a date filter")
      return
    }
  }

  @Test("Day filters cover exactly one day")
  func dayIntervals() {
    let today = EventFiltering.interval(for: .today, now: now, calendar: calendar)
    #expect(today.start == Fixture.date("2026-01-07T00:00:00Z"))
    #expect(today.end == Fixture.date("2026-01-08T00:00:00Z"))

    let tomorrow = EventFiltering.interval(for: .tomorrow, now: now, calendar: calendar)
    #expect(tomorrow.start == Fixture.date("2026-01-08T00:00:00Z"))

    let yesterday = EventFiltering.interval(for: .yesterday, now: now, calendar: calendar)
    #expect(yesterday.start == Fixture.date("2026-01-06T00:00:00Z"))

    let explicit = EventFiltering.interval(
      for: .date(Fixture.date("2026-03-04T18:00:00Z")), now: now, calendar: calendar)
    #expect(explicit.start == Fixture.date("2026-03-04T00:00:00Z"))
  }

  @Test("Upcoming and past use the configurable window")
  func windowedIntervals() {
    let upcoming = EventFiltering.interval(for: .upcoming, now: now, calendar: calendar, windowDays: 7)
    #expect(upcoming.start == now)
    #expect(upcoming.end == Fixture.date("2026-01-14T00:00:00Z"))

    let past = EventFiltering.interval(for: .past, now: now, calendar: calendar, windowDays: 2)
    #expect(past.start == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(past.end == now)

    let defaultWindow = EventFiltering.interval(for: .upcoming, now: now, calendar: calendar)
    #expect(defaultWindow.duration > 0)
  }

  @Test("Week, next week, month, and all produce sane ranges")
  func coarseIntervals() {
    let week = EventFiltering.interval(for: .week, now: now, calendar: calendar)
    #expect(week.contains(now))

    let nextWeek = EventFiltering.interval(for: .nextWeek, now: now, calendar: calendar)
    #expect(nextWeek.start >= week.end)

    let month = EventFiltering.interval(for: .month, now: now, calendar: calendar)
    #expect(month.contains(now))

    let all = EventFiltering.interval(for: .all, now: now, calendar: calendar)
    #expect(all.contains(now))
    #expect(all.duration > 700 * 86_400)

    let explicit = DateInterval(start: now, end: now.addingTimeInterval(60))
    #expect(EventFiltering.interval(for: .range(explicit), now: now, calendar: calendar) == explicit)
  }

  @Test("Explicit from/to overrides the filter fallback")
  func explicitInterval() throws {
    let fallback = DateInterval(start: now, end: now.addingTimeInterval(3600))
    #expect(
      try EventFiltering.explicitInterval(from: nil, to: nil, fallback: fallback, calendar: calendar)
        == fallback)

    let ranged = try EventFiltering.explicitInterval(
      from: ParsedUserDate(date: Fixture.date("2026-01-05T00:00:00Z"), isDateOnly: true),
      to: ParsedUserDate(date: Fixture.date("2026-01-06T00:00:00Z"), isDateOnly: true),
      fallback: fallback,
      calendar: calendar
    )
    // A date-only `--to` includes the whole day.
    #expect(ranged.start == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(ranged.end == Fixture.date("2026-01-07T00:00:00Z"))

    #expect(throws: CalCoreError.self) {
      _ = try EventFiltering.explicitInterval(
        from: ParsedUserDate(date: Fixture.date("2026-01-08T00:00:00Z"), isDateOnly: false),
        to: ParsedUserDate(date: Fixture.date("2026-01-05T00:00:00Z"), isDateOnly: false),
        fallback: fallback,
        calendar: calendar
      )
    }
  }

  @Test("Sorting orders by start, then all-day, then title")
  func sorting() {
    let late = Fixture.event(id: "B", title: "Late", start: "2026-01-05T15:00:00Z", end: "2026-01-05T16:00:00Z")
    let early = Fixture.event(id: "A", title: "Early", start: "2026-01-05T09:00:00Z", end: "2026-01-05T10:00:00Z")
    let allDay = Fixture.event(
      id: "C", title: "Holiday", start: "2026-01-05T09:00:00Z", end: "2026-01-05T09:00:00Z", isAllDay: true)
    let sameTime = Fixture.event(
      id: "D", title: "Zebra", start: "2026-01-05T09:00:00Z",
      end: "2026-01-05T10:00:00Z")

    let sorted = EventFiltering.sort([late, early, allDay, sameTime])
    #expect(sorted.map(\.id) == ["C", "A", "D", "B"])
  }

  @Test("Grouping repeats multi-day events on each covered day")
  func groupingMultiDay() {
    let interval = DateInterval(
      start: Fixture.date("2026-01-05T00:00:00Z"), end: Fixture.date("2026-01-09T00:00:00Z"))
    let trip = Fixture.event(
      id: "TRIP", title: "Trip", start: "2026-01-05T00:00:00Z", end: "2026-01-07T00:00:00Z", isAllDay: true)
    let standup = Fixture.event(id: "S", start: "2026-01-06T09:00:00Z", end: "2026-01-06T09:15:00Z")

    let days = EventFiltering.groupByDay([trip, standup], interval: interval, calendar: calendar)
    #expect(days.count == 3)
    #expect(days[0].date == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(days[0].events.map(\.id) == ["TRIP"])
    #expect(days[1].events.map(\.id).sorted() == ["S", "TRIP"])
    #expect(days[2].events.map(\.id) == ["TRIP"])
  }

  @Test("A timed event ending at midnight stays on its start day")
  func groupingMidnightBoundary() {
    let interval = DateInterval(
      start: Fixture.date("2026-01-05T00:00:00Z"), end: Fixture.date("2026-01-07T00:00:00Z"))
    let evening = Fixture.event(id: "E", start: "2026-01-05T22:00:00Z", end: "2026-01-06T00:00:00Z")

    let days = EventFiltering.groupByDay([evening], interval: interval, calendar: calendar)
    #expect(days.count == 1)
    #expect(days[0].date == Fixture.date("2026-01-05T00:00:00Z"))
  }

  @Test("EventItem knows which days it covers")
  func eventSpans() {
    let trip = Fixture.event(start: "2026-01-05T00:00:00Z", end: "2026-01-07T12:00:00Z")
    #expect(trip.spans(Fixture.date("2026-01-06T18:00:00Z"), calendar: calendar))
    #expect(!trip.spans(Fixture.date("2026-01-08T00:00:00Z"), calendar: calendar))
  }
}
