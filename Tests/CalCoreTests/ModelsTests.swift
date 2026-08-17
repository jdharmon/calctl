import Foundation
import Testing

@testable import CalCore

@MainActor
struct ModelsTests {
  @Test("Recurrence rules render readable descriptions")
  func recurrenceDisplay() {
    #expect(RecurrenceRule(frequency: .daily).displayString == "daily")
    #expect(RecurrenceRule(frequency: .weekly, interval: 2).displayString == "every 2 weeks")
    #expect(RecurrenceRule(frequency: .monthly, interval: 3).displayString == "every 3 months")
    #expect(RecurrenceRule(frequency: .yearly, interval: 4).displayString == "every 4 years")
    #expect(RecurrenceRule(frequency: .daily, interval: 5).displayString == "every 5 days")
    #expect(
      RecurrenceRule(frequency: .weekly, daysOfWeek: [.monday, .wednesday]).displayString
        == "weekly on MON,WED")
    #expect(
      RecurrenceRule(frequency: .weekly, end: .occurrenceCount(4)).displayString == "weekly 4 times")
    #expect(
      RecurrenceRule(frequency: .weekly, end: .endDate(Fixture.date("2026-06-01T00:00:00Z")))
        .displayString.hasPrefix("weekly until "))
  }

  @Test("Weekday indexes match Calendar numbering")
  func weekdayIndexes() {
    #expect(Weekday.sunday.index == 1)
    #expect(Weekday.saturday.index == 7)
    #expect(Weekday(index: 2) == .monday)
    #expect(Weekday(index: 0) == nil)
    #expect(Weekday(index: 8) == nil)
    #expect(Weekday.wednesday.shortName == "WED")
  }

  @Test("Alarms describe themselves relative to the start")
  func alarmDisplay() {
    #expect(EventAlarm.relative(-900).displayString == "15m before")
    #expect(EventAlarm.relative(1800).displayString == "30m after")
    #expect(EventAlarm.relative(0).displayString == "at start")
    #expect(!EventAlarm.absolute(Fixture.date("2026-01-05T08:45:00Z")).displayString.isEmpty)
  }

  @Test("Alarms round-trip through Codable with a stable shape")
  func alarmCoding() throws {
    let alarms: [EventAlarm] = [.relative(-900), .absolute(Fixture.date("2026-01-05T08:45:00Z"))]
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(alarms)
    #expect(String(data: data, encoding: .utf8)?.contains("\"offsetSeconds\"") == true)

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    #expect(try decoder.decode([EventAlarm].self, from: data) == alarms)

    let bogus = Data(#"{"kind":"nope"}"#.utf8)
    #expect(throws: (any Error).self) { _ = try decoder.decode(EventAlarm.self, from: bogus) }
  }

  @Test("Recurrence ends round-trip through Codable")
  func recurrenceEndCoding() throws {
    let ends: [RecurrenceEnd] = [.occurrenceCount(3), .endDate(Fixture.date("2026-06-01T00:00:00Z"))]
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(ends)

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    #expect(try decoder.decode([RecurrenceEnd].self, from: data) == ends)

    let bogus = Data(#"{"kind":"nope"}"#.utf8)
    #expect(throws: (any Error).self) { _ = try decoder.decode(RecurrenceEnd.self, from: bogus) }
  }

  @Test("Events round-trip through Codable")
  func eventCoding() throws {
    let event = Fixture.event(
      notes: "Notes",
      location: "Room 1",
      url: URL(string: "https://example.com"),
      recurrenceRule: RecurrenceRule(frequency: .weekly),
      alarms: [.relative(-600)],
      attendees: [EventAttendee(name: "Ada", email: "ada@example.com", role: .required, status: .accepted)]
    )
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    #expect(try decoder.decode(EventItem.self, from: encoder.encode(event)) == event)
  }

  @Test("Attendees fall back through name, email, then a placeholder")
  func attendeeDisplayName() {
    #expect(EventAttendee(name: "Ada", email: "ada@example.com").displayName == "Ada")
    #expect(EventAttendee(name: nil, email: "ada@example.com").displayName == "ada@example.com")
    #expect(EventAttendee(name: "", email: "").displayName == "(unknown)")
  }

  @Test("Event duration never goes negative")
  func duration() {
    #expect(Fixture.event().duration == 900)
    let inverted = Fixture.event(start: "2026-01-05T10:00:00Z", end: "2026-01-05T09:00:00Z")
    #expect(inverted.duration == 0)
  }

  @Test("Updates report whether anything changed")
  func updateChangeDetection() {
    #expect(!EventUpdate().hasChanges)
    #expect(EventUpdate(title: "New").hasChanges)
    #expect(EventUpdate(notes: .some(nil)).hasChanges)
    #expect(EventUpdate(alarms: .some([])).hasChanges)
    #expect(EventUpdate(calendarTarget: .name("Work")).hasChanges)
  }

  @Test("Drafts keep their defaults")
  func draftDefaults() {
    let timing = EventTiming(
      start: Fixture.date("2026-01-05T09:00:00Z"), end: Fixture.date("2026-01-05T10:00:00Z"), isAllDay: false)
    let draft = EventDraft(title: "Focus", timing: timing)
    #expect(draft.availability == .busy)
    #expect(draft.alarms.isEmpty)
    #expect(draft.recurrenceRule == nil)
    #expect(draft.notes == nil)
  }

  @Test("Calendar info carries its defaults")
  func calendarDefaults() {
    let info = CalendarInfo(id: "A", title: "Work")
    #expect(info.allowsModifications)
    #expect(!info.isSubscribed)
    #expect(info.type == "unknown")
    #expect(info.color == nil)
  }

  @Test("Spans map to their CLI spellings")
  func spanRawValues() {
    #expect(EventSpan.thisEvent.rawValue == "this")
    #expect(EventSpan.futureEvents.rawValue == "future")
  }
}
