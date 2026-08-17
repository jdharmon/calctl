import Foundation
import Testing

@testable import CalCore

@MainActor
struct EventTimingTests {
  private let calendar = Fixture.calendar
  private var now: Date { Fixture.date("2026-01-05T14:30:00Z") }

  private func parsed(_ iso: String, dateOnly: Bool = false) -> ParsedUserDate {
    ParsedUserDate(date: Fixture.date(iso), isDateOnly: dateOnly)
  }

  @Test("Missing start defaults to now with a one hour duration")
  func defaults() throws {
    let timing = try EventTiming.resolve(
      start: nil, end: nil, duration: nil, allDay: false, now: now,
      calendar: calendar)
    #expect(timing.start == now)
    #expect(timing.end == now.addingTimeInterval(3600))
    #expect(!timing.isAllDay)
  }

  @Test("Explicit duration wins over the default")
  func explicitDuration() throws {
    let timing = try EventTiming.resolve(
      start: parsed("2026-01-05T09:00:00Z"), end: nil, duration: 900, allDay: false, now: now, calendar: calendar)
    #expect(timing.end == Fixture.date("2026-01-05T09:15:00Z"))
  }

  @Test("A date-only start becomes an all-day event ending on the same day")
  func dateOnlyBecomesAllDay() throws {
    let timing = try EventTiming.resolve(
      start: parsed("2026-01-05T00:00:00Z", dateOnly: true), end: nil, duration: nil, allDay: false, now: now,
      calendar: calendar)
    #expect(timing.isAllDay)
    #expect(timing.start == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(timing.end == Fixture.date("2026-01-05T00:00:00Z"))
  }

  @Test("All-day ranges keep the last covered day as the end")
  func allDayRange() throws {
    let timing = try EventTiming.resolve(
      start: parsed("2026-07-01T00:00:00Z", dateOnly: true),
      end: parsed("2026-07-14T00:00:00Z", dateOnly: true),
      duration: nil,
      allDay: true,
      now: now,
      calendar: calendar
    )
    #expect(timing.isAllDay)
    #expect(timing.end == Fixture.date("2026-07-14T00:00:00Z"))
  }

  @Test("A date-only start with a duration stays timed")
  func dateOnlyWithDurationIsTimed() throws {
    let timing = try EventTiming.resolve(
      start: parsed("2026-01-05T00:00:00Z", dateOnly: true), end: nil, duration: 1800, allDay: false, now: now,
      calendar: calendar)
    #expect(!timing.isAllDay)
    #expect(timing.end == Fixture.date("2026-01-05T00:30:00Z"))
  }

  @Test("A bare end time re-anchors onto the start day")
  func endReanchors() throws {
    // `--end 15:30` parses against today, but the event starts on the 9th.
    let timing = try EventTiming.resolve(
      start: parsed("2026-01-09T14:00:00Z"),
      end: parsed("2026-01-05T15:30:00Z"),
      duration: nil,
      allDay: false,
      now: now,
      calendar: calendar
    )
    #expect(timing.start == Fixture.date("2026-01-09T14:00:00Z"))
    #expect(timing.end == Fixture.date("2026-01-09T15:30:00Z"))
  }

  @Test("Conflicting and invalid ranges are rejected")
  func invalidRanges() {
    #expect(throws: CalCoreError.self) {
      _ = try EventTiming.resolve(
        start: parsed("2026-01-05T09:00:00Z"), end: parsed("2026-01-05T10:00:00Z"), duration: 900, allDay: false,
        now: now, calendar: calendar)
    }
    #expect(throws: CalCoreError.self) {
      _ = try EventTiming.resolve(
        start: parsed("2026-01-05T09:00:00Z"), end: nil, duration: -60, allDay: false, now: now, calendar: calendar)
    }
    #expect(throws: CalCoreError.self) {
      _ = try EventTiming.resolve(
        start: parsed("2026-07-14T00:00:00Z", dateOnly: true),
        end: parsed("2026-07-01T00:00:00Z", dateOnly: true),
        duration: nil, allDay: true, now: now, calendar: calendar)
    }
  }

  @Test("Editing with no timing inputs returns nil")
  func applyingNoInputs() throws {
    let current = EventTiming(
      start: Fixture.date("2026-01-05T09:00:00Z"), end: Fixture.date("2026-01-05T10:00:00Z"), isAllDay: false)
    #expect(
      try EventTiming.applying(to: current, start: nil, end: nil, duration: nil, allDay: nil, calendar: calendar)
        == nil)
  }

  @Test("Moving an event keeps its length")
  func applyingStartKeepsDuration() throws {
    let current = EventTiming(
      start: Fixture.date("2026-01-05T09:00:00Z"), end: Fixture.date("2026-01-05T10:30:00Z"), isAllDay: false)
    let updated = try EventTiming.applying(
      to: current, start: parsed("2026-01-06T13:00:00Z"), end: nil, duration: nil, allDay: nil, calendar: calendar)
    #expect(updated?.start == Fixture.date("2026-01-06T13:00:00Z"))
    #expect(updated?.end == Fixture.date("2026-01-06T14:30:00Z"))
  }

  @Test("Changing only the duration keeps the start")
  func applyingDuration() throws {
    let current = EventTiming(
      start: Fixture.date("2026-01-05T09:00:00Z"), end: Fixture.date("2026-01-05T10:00:00Z"), isAllDay: false)
    let updated = try EventTiming.applying(
      to: current, start: nil, end: nil, duration: 2700, allDay: nil, calendar: calendar)
    #expect(updated?.start == current.start)
    #expect(updated?.end == Fixture.date("2026-01-05T09:45:00Z"))
  }

  @Test("Converting to all-day snaps to day boundaries")
  func applyingAllDay() throws {
    let current = EventTiming(
      start: Fixture.date("2026-01-05T09:00:00Z"), end: Fixture.date("2026-01-05T10:00:00Z"), isAllDay: false)
    let updated = try EventTiming.applying(
      to: current, start: nil, end: nil, duration: nil, allDay: true, calendar: calendar)
    #expect(updated?.isAllDay == true)
    #expect(updated?.start == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(updated?.end == Fixture.date("2026-01-05T00:00:00Z"))
  }

  @Test("Converting an all-day event to timed uses a real duration")
  func applyingNoAllDay() throws {
    let current = EventTiming(
      start: Fixture.date("2026-01-05T00:00:00Z"), end: Fixture.date("2026-01-05T00:00:00Z"), isAllDay: true)
    let updated = try EventTiming.applying(
      to: current, start: parsed("2026-01-05T11:00:00Z"), end: nil, duration: nil, allDay: false, calendar: calendar)
    #expect(updated?.isAllDay == false)
    #expect(updated?.start == Fixture.date("2026-01-05T11:00:00Z"))
    #expect(updated?.end == Fixture.date("2026-01-05T12:00:00Z"))
  }

  @Test("EventItem exposes its timing")
  func eventItemTiming() {
    let timing = Fixture.event().timing
    #expect(timing.start == Fixture.date("2026-01-05T09:00:00Z"))
    #expect(timing.duration == 900)
    #expect(!timing.isAllDay)
  }
}
