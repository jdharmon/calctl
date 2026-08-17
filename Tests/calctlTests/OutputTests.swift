import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct OutputTests {
  private let calendar = Sample.calendar

  @Test("Runtime flags select the output format")
  func runtimeFormats() {
    #expect(RuntimeOptions(parsedValues: Values.make()).outputFormat == .standard)
    #expect(RuntimeOptions(parsedValues: Values.make(flags: ["jsonOutput"])).outputFormat == .json)
    #expect(RuntimeOptions(parsedValues: Values.make(flags: ["plainOutput"])).outputFormat == .plain)
    #expect(RuntimeOptions(parsedValues: Values.make(flags: ["quiet"])).outputFormat == .quiet)
    #expect(
      RuntimeOptions(parsedValues: Values.make(options: ["format": ["table"]])).outputFormat == .table)
    // Explicit flags win over --format.
    #expect(
      RuntimeOptions(parsedValues: Values.make(options: ["format": ["table"]], flags: ["jsonOutput"]))
        .outputFormat == .json)
  }

  @Test("Format names validate")
  func formatValidation() throws {
    #expect(try RuntimeOptions.outputFormat(named: nil) == .standard)
    #expect(try RuntimeOptions.outputFormat(named: "text") == .standard)
    #expect(try RuntimeOptions.outputFormat(named: "plain") == .plain)
    #expect(try RuntimeOptions.outputFormat(named: "quiet") == .quiet)
    #expect(try RuntimeOptions.outputFormat(named: "json") == .json)
    #expect(throws: CalCoreError.self) { _ = try RuntimeOptions.outputFormat(named: "yaml") }
    #expect(throws: CalCoreError.self) {
      try RuntimeOptions(parsedValues: Values.make(options: ["format": ["yaml"]])).validate()
    }
    #expect(throws: Never.self) { try RuntimeOptions(parsedValues: Values.make()).validate() }
  }

  @Test("Other runtime flags are captured")
  func otherRuntimeFlags() {
    let runtime = RuntimeOptions(parsedValues: Values.make(flags: ["noColor", "noInput"]))
    #expect(runtime.noColor)
    #expect(runtime.noInput)
    #expect(!runtime.quiet)
  }

  @Test("Time ranges mark multi-day and all-day events")
  func timeRanges() {
    #expect(OutputRenderer.timeRange(for: Sample.event(), calendar: calendar) == "09:00-09:15")
    #expect(
      OutputRenderer.timeRange(
        for: Sample.event(isAllDay: true), calendar: calendar) == "all-day")
    #expect(
      OutputRenderer.timeRange(
        for: Sample.event(start: "2026-01-05T23:00:00Z", end: "2026-01-06T01:00:00Z"), calendar: calendar
      )
      .hasSuffix("+"))
  }

  @Test("Padding aligns the time column without truncating")
  func padding() {
    #expect(OutputRenderer.pad("ab", to: 5) == "ab   ")
    #expect(OutputRenderer.pad("abcdef", to: 3) == "abcdef")
  }

  @Test("Attributes surface only the notable fields")
  func attributes() {
    #expect(OutputRenderer.attributes(for: Sample.event()).isEmpty)

    let noisy = Sample.event(
      location: "Room 3",
      availability: .free,
      status: .canceled,
      recurrenceRule: RecurrenceRule(frequency: .weekly)
    )
    let text = OutputRenderer.attributes(for: noisy)
    #expect(text.contains("repeat=weekly"))
    #expect(text.contains("free"))
    #expect(text.contains("canceled"))
    #expect(text.contains("@Room 3"))
  }

  @Test("When descriptions cover timed, multi-day, and all-day events")
  func whenDescriptions() {
    #expect(OutputRenderer.whenDescription(for: Sample.event(), calendar: calendar).contains("(15m)"))
    #expect(
      OutputRenderer.whenDescription(for: Sample.event(isAllDay: true), calendar: calendar)
        .hasSuffix("(all-day)"))

    let trip = Sample.event(start: "2026-07-01T00:00:00Z", end: "2026-07-03T00:00:00Z", isAllDay: true)
    let tripText = OutputRenderer.whenDescription(for: trip, calendar: calendar)
    #expect(tripText.contains(" - "))
    #expect(tripText.hasSuffix("(all-day)"))

    let overnight = Sample.event(start: "2026-01-05T23:00:00Z", end: "2026-01-06T01:00:00Z")
    #expect(OutputRenderer.whenDescription(for: overnight, calendar: calendar).contains("(2h)"))
  }

  @Test("Attendee descriptions include role, status, and self")
  func attendeeDescriptions() {
    let attendee = EventAttendee(
      name: "Ada", email: "ada@example.com", role: .required, status: .accepted, isCurrentUser: true)
    let text = OutputRenderer.describe(attendee)
    #expect(text.contains("Ada"))
    #expect(text.contains("<ada@example.com>"))
    #expect(text.contains("required"))
    #expect(text.contains("accepted"))
    #expect(text.contains("you"))

    #expect(OutputRenderer.describe(EventAttendee(name: "Bob", email: nil)) == "Bob")
  }

  @Test("Plain lines are stable and tab-separated")
  func plainLines() {
    let fields = OutputRenderer.plainLine(for: Sample.event()).split(separator: "\t", omittingEmptySubsequences: false)
    #expect(fields.count == 6)
    #expect(fields[0] == "EVENT-1")
    #expect(fields[1] == "2026-01-05T09:00:00Z")
    #expect(fields[3] == "0")
    #expect(fields[5] == "Standup")

    let summary = CalendarSummary(
      id: "CAL", title: "Work", color: nil, source: "iCloud", type: "caldav", writable: true, eventCount: 3)
    let calendarFields = OutputRenderer.plainLine(for: summary).split(separator: "\t")
    #expect(calendarFields.count == 6)
    #expect(calendarFields[5] == "3")
  }

  @Test("Short IDs stay readable")
  func shortIDs() {
    #expect(OutputRenderer.shortID("ABCDEFGHIJKL") == "ABCDEFGH")
    #expect(OutputRenderer.shortID("AB") == "AB")
  }

  @Test("Deep links encode the event and its occurrence")
  func links() {
    let url = EventLinks.eventURL(id: "EV/1", occurrenceDate: Sample.date("2026-01-05T09:00:00Z"))
    #expect(url.absoluteString.hasPrefix("ical://ekevent/20260105T090000Z/"))
    #expect(url.absoluteString.contains("method=show"))

    #expect(EventLinks.eventURL(id: "EV1").absoluteString == "ical://ekevent/EV1?method=show&options=more")
    #expect(EventLinks.calendarApp.absoluteString == "ical://")
    #expect(EventLinks.occurrenceComponent(Sample.date("2026-01-05T09:00:00Z")) == "20260105T090000Z")
  }
}
