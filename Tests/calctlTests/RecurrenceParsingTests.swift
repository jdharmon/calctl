import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct RecurrenceParsingTests {
  @Test("Named frequencies parse")
  func namedFrequencies() throws {
    #expect(try RecurrenceParsing.parseBase("daily") == RecurrenceRule(frequency: .daily))
    #expect(try RecurrenceParsing.parseBase("WEEKLY") == RecurrenceRule(frequency: .weekly))
    #expect(try RecurrenceParsing.parseBase("biweekly") == RecurrenceRule(frequency: .weekly, interval: 2))
    #expect(try RecurrenceParsing.parseBase("monthly") == RecurrenceRule(frequency: .monthly))
    #expect(try RecurrenceParsing.parseBase("annually") == RecurrenceRule(frequency: .yearly))
  }

  @Test("weekdays expands to Monday through Friday")
  func weekdaysShorthand() throws {
    let rule = try RecurrenceParsing.parseBase("weekdays")
    #expect(rule.frequency == .weekly)
    #expect(rule.daysOfWeek == [.monday, .tuesday, .wednesday, .thursday, .friday])
  }

  @Test("every N units parses")
  func customIntervals() throws {
    #expect(try RecurrenceParsing.parseBase("every 3 days") == RecurrenceRule(frequency: .daily, interval: 3))
    #expect(try RecurrenceParsing.parseBase("every 6 months") == RecurrenceRule(frequency: .monthly, interval: 6))
    #expect(try RecurrenceParsing.parseBase("every 2 years") == RecurrenceRule(frequency: .yearly, interval: 2))
  }

  @Test("Malformed repeat values are rejected")
  func invalidRules() {
    for value in ["", "sometimes", "every day", "every 0 days", "every -1 weeks", "every 2 fortnights"] {
      #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseBase(value) }
    }
  }

  @Test("Weekday lists parse and de-duplicate")
  func weekdayLists() throws {
    #expect(try RecurrenceParsing.parseWeekdays("mon,wed,fri") == [.monday, .wednesday, .friday])
    #expect(try RecurrenceParsing.parseWeekdays("Tuesday Thursday") == [.tuesday, .thursday])
    #expect(try RecurrenceParsing.parseWeekdays("sat,sat,sun") == [.saturday, .sunday])
    #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseWeekdays("funday") }
    #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseWeekdays("") }
    #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseWeekdays("m") }
  }

  @Test("Repeat ends are mutually exclusive")
  func ends() throws {
    #expect(try RecurrenceParsing.parseEnd(until: nil, count: nil) == nil)
    #expect(try RecurrenceParsing.parseEnd(until: nil, count: "5") == .occurrenceCount(5))
    #expect(try RecurrenceParsing.parseEnd(until: "2026-06-01", count: nil) != nil)
    #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseEnd(until: "2026-06-01", count: "5") }
    #expect(throws: CalCoreError.self) { _ = try RecurrenceParsing.parseEnd(until: nil, count: "0") }
  }

  @Test("--repeat-days overrides the shorthand's weekdays")
  func daysOverride() throws {
    let rule = try RecurrenceParsing.parse(rule: "weekdays", days: "mon,fri", until: nil, count: nil)
    #expect(rule.daysOfWeek == [.monday, .friday])
  }

  @Test("--repeat-days needs a non-daily frequency")
  func daysRequireCompatibleFrequency() {
    #expect(throws: CalCoreError.self) {
      _ = try RecurrenceParsing.parse(rule: "daily", days: "mon", until: nil, count: nil)
    }
  }

  @Test("A full rule carries every modifier")
  func fullRule() throws {
    let rule = try RecurrenceParsing.parse(rule: "weekly", days: "tue,thu", until: nil, count: "8")
    #expect(rule.frequency == .weekly)
    #expect(rule.daysOfWeek == [.tuesday, .thursday])
    #expect(rule.end == .occurrenceCount(8))
    #expect(rule.displayString == "weekly on TUE,THU 8 times")
  }
}
