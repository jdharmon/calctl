import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct EditCommandTests {
  @Test("All-day flags are mutually exclusive")
  func allDayFlags() throws {
    #expect(try EditCommand.allDayUpdate(allDay: false, noAllDay: false) == nil)
    #expect(try EditCommand.allDayUpdate(allDay: true, noAllDay: false) == true)
    #expect(try EditCommand.allDayUpdate(allDay: false, noAllDay: true) == false)
    #expect(throws: CalCoreError.self) { _ = try EditCommand.allDayUpdate(allDay: true, noAllDay: true) }
  }

  @Test("Clearable fields use a double optional to distinguish set from clear")
  func clearableFields() throws {
    #expect(try EditCommand.clearable(value: nil, clear: false, option: "notes") == nil)

    let set = try EditCommand.clearable(value: "Hello", clear: false, option: "notes")
    #expect(set == .some("Hello"))

    let cleared = try EditCommand.clearable(value: nil, clear: true, option: "notes")
    #expect(cleared != nil)
    #expect(cleared! == nil)

    #expect(throws: CalCoreError.self) {
      _ = try EditCommand.clearable(value: "Hello", clear: true, option: "notes")
    }
  }

  @Test("URL edits validate and clear")
  func urlEdits() throws {
    #expect(try EditCommand.clearableURL(value: nil, clear: false) == nil)
    #expect(
      try EditCommand.clearableURL(value: "https://example.com", clear: false)! == URL(string: "https://example.com"))

    let cleared = try EditCommand.clearableURL(value: nil, clear: true)
    #expect(cleared != nil)
    #expect(cleared! == nil)

    #expect(throws: CalCoreError.self) {
      _ = try EditCommand.clearableURL(value: "https://example.com", clear: true)
    }
    #expect(throws: CalCoreError.self) { _ = try EditCommand.clearableURL(value: "nope", clear: false) }
  }

  @Test("Alarm edits replace or clear the whole set")
  func alarmEdits() throws {
    #expect(try EditCommand.alarmsUpdate(values: Values.make()) == nil)

    let replaced = try EditCommand.alarmsUpdate(values: Values.make(options: ["alarm": ["15m", "1h"]]))
    #expect(replaced! == [.relative(-900), .relative(-3600)])

    let cleared = try EditCommand.alarmsUpdate(values: Values.make(flags: ["clearAlarms"]))
    #expect(cleared! == [])

    #expect(throws: CalCoreError.self) {
      _ = try EditCommand.alarmsUpdate(
        values: Values.make(options: ["alarm": ["15m"]], flags: ["clearAlarms"]))
    }
  }

  @Test("Recurrence edits set or remove the rule")
  func recurrenceEdits() throws {
    #expect(try EditCommand.recurrenceUpdate(values: Values.make()) == nil)

    let set = try EditCommand.recurrenceUpdate(values: Values.make(options: ["repeat": ["weekly"]]))
    #expect(set! == RecurrenceRule(frequency: .weekly))

    let removed = try EditCommand.recurrenceUpdate(values: Values.make(flags: ["noRepeat"]))
    #expect(removed != nil)
    #expect(removed! == nil)

    #expect(throws: CalCoreError.self) {
      _ = try EditCommand.recurrenceUpdate(
        values: Values.make(options: ["repeat": ["weekly"]], flags: ["noRepeat"]))
    }
  }

  @Test("Repeat modifiers without --repeat are rejected")
  func orphanRepeatModifiers() {
    for option in ["repeatDays", "repeatUntil", "repeatCount"] {
      #expect(throws: CalCoreError.self) {
        _ = try EditCommand.recurrenceUpdate(values: Values.make(options: [option: ["mon"]]))
      }
      #expect(throws: CalCoreError.self) {
        _ = try AddCommand.validateRecurrenceModifiers(
          values: Values.make(options: [option: ["mon"]]), hasRule: false)
      }
    }
    #expect(throws: Never.self) {
      try AddCommand.validateRecurrenceModifiers(
        values: Values.make(options: ["repeatDays": ["mon"]]), hasRule: true)
    }
  }

  @Test("An update with no options reports no changes")
  func emptyUpdate() throws {
    let update = try EditCommand.buildUpdate(values: Values.make(), current: Sample.event())
    #expect(!update.hasChanges)
  }

  @Test("A full update carries every field through")
  func populatedUpdate() throws {
    let values = Values.make(
      options: [
        "title": ["New title"],
        "notes": ["Deck ready"],
        "location": ["Room 9"],
        "url": ["https://example.com"],
        "availability": ["free"],
        "duration": ["45m"],
        "alarm": ["10m"],
        "repeat": ["weekly"],
        "calendar": ["Personal"],
      ]
    )
    let update = try EditCommand.buildUpdate(values: values, current: Sample.event())

    #expect(update.hasChanges)
    #expect(update.title == "New title")
    #expect(update.notes! == "Deck ready")
    #expect(update.location! == "Room 9")
    #expect(update.url! == URL(string: "https://example.com"))
    #expect(update.availability == .free)
    #expect(update.alarms! == [.relative(-600)])
    #expect(update.recurrenceRule! == RecurrenceRule(frequency: .weekly))
    #expect(update.calendarTarget == .name("Personal"))
    #expect(update.timing?.end == Sample.date("2026-01-05T09:45:00Z"))
  }
}
