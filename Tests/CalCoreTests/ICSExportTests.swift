import Foundation
import Testing

@testable import CalCore

@MainActor
struct ICSExportTests {
  private let calendar = Fixture.calendar
  private var now: Date { Fixture.date("2026-01-05T12:00:00Z") }

  @Test("A rendered calendar is well formed")
  func envelope() {
    let ics = ICSExport.render([Fixture.event()], now: now, calendar: calendar)
    #expect(ics.hasPrefix("BEGIN:VCALENDAR\r\n"))
    #expect(ics.hasSuffix("END:VCALENDAR\r\n"))
    #expect(ics.contains("PRODID:\(ICSExport.productID)"))
    #expect(ics.contains("BEGIN:VEVENT"))
    #expect(ics.contains("UID:EVENT-1"))
    #expect(ics.contains("DTSTART:20260105T090000Z"))
    #expect(ics.contains("DTEND:20260105T091500Z"))
    #expect(ics.contains("SUMMARY:Standup"))
  }

  @Test("All-day events use exclusive DATE values")
  func allDay() {
    let holiday = Fixture.event(
      title: "Holiday", start: "2026-07-01T00:00:00Z", end: "2026-07-03T00:00:00Z", isAllDay: true)
    let lines = ICSExport.vevent(holiday, now: now, calendar: calendar)
    #expect(lines.contains("DTSTART;VALUE=DATE:20260701"))
    // RFC 5545 DTEND is exclusive, so the last covered day is 07-03.
    #expect(lines.contains("DTEND;VALUE=DATE:20260704"))
  }

  @Test("Optional fields only appear when present")
  func optionalFields() {
    let bare = ICSExport.vevent(Fixture.event(), now: now, calendar: calendar)
    #expect(!bare.contains { $0.hasPrefix("LOCATION:") })
    #expect(!bare.contains { $0.hasPrefix("DESCRIPTION:") })
    #expect(!bare.contains { $0.hasPrefix("URL:") })
    #expect(bare.contains("TRANSP:OPAQUE"))

    let rich = ICSExport.vevent(
      Fixture.event(
        notes: "Bring slides",
        location: "Room 2",
        url: URL(string: "https://example.com/x"),
        availability: .free,
        status: .confirmed
      ),
      now: now,
      calendar: calendar
    )
    #expect(rich.contains("LOCATION:Room 2"))
    #expect(rich.contains("DESCRIPTION:Bring slides"))
    #expect(rich.contains("URL:https://example.com/x"))
    #expect(rich.contains("TRANSP:TRANSPARENT"))
    #expect(rich.contains("STATUS:CONFIRMED"))
  }

  @Test("Recurrence renders as an RRULE")
  func rrules() {
    #expect(ICSExport.rrule(RecurrenceRule(frequency: .daily), calendar: calendar) == "FREQ=DAILY")
    #expect(
      ICSExport.rrule(RecurrenceRule(frequency: .weekly, interval: 2), calendar: calendar)
        == "FREQ=WEEKLY;INTERVAL=2")
    #expect(
      ICSExport.rrule(
        RecurrenceRule(frequency: .weekly, daysOfWeek: [.monday, .wednesday, .friday]), calendar: calendar)
        == "FREQ=WEEKLY;BYDAY=MO,WE,FR")
    #expect(
      ICSExport.rrule(RecurrenceRule(frequency: .daily, end: .occurrenceCount(5)), calendar: calendar)
        == "FREQ=DAILY;COUNT=5")
    #expect(
      ICSExport.rrule(
        RecurrenceRule(frequency: .daily, end: .endDate(Fixture.date("2026-06-01T00:00:00Z"))),
        calendar: calendar) == "FREQ=DAILY;UNTIL=20260601T000000Z")
  }

  @Test("Alarms render as VALARM blocks")
  func alarms() {
    let relative = ICSExport.valarm(.relative(-900))
    #expect(relative.first == "BEGIN:VALARM")
    #expect(relative.contains("TRIGGER:-PT15M"))

    let absolute = ICSExport.valarm(.absolute(Fixture.date("2026-01-05T08:45:00Z")))
    #expect(absolute.contains("TRIGGER;VALUE=DATE-TIME:20260105T084500Z"))
  }

  @Test("Durations follow RFC 5545")
  func durations() {
    #expect(ICSExport.duration(0) == "PT0S")
    #expect(ICSExport.duration(-900) == "-PT15M")
    #expect(ICSExport.duration(3600) == "PT1H")
    #expect(ICSExport.duration(-90_000) == "-P1DT1H")
    #expect(ICSExport.duration(-45) == "-PT45S")
  }

  @Test("Special characters are escaped")
  func escaping() {
    #expect(ICSExport.escape("a,b;c") == "a\\,b\\;c")
    #expect(ICSExport.escape("line1\nline2") == "line1\\nline2")
    #expect(ICSExport.escape("line1\r\nline2") == "line1\\nline2")
    #expect(ICSExport.escape("back\\slash") == "back\\\\slash")
  }

  @Test("Long lines fold with a leading space")
  func folding() {
    #expect(ICSExport.fold("short") == ["short"])
    let long = String(repeating: "x", count: 200)
    let folded = ICSExport.fold(long)
    #expect(folded.count > 1)
    #expect(folded.dropFirst().allSatisfy { $0.hasPrefix(" ") })
    #expect(folded.joined().replacingOccurrences(of: " ", with: "") == long)
  }
}
