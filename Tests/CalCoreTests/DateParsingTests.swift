import Foundation
import Testing

@testable import CalCore

@MainActor
struct DateParsingTests {
  private let calendar = Fixture.calendar
  private var now: Date { Fixture.date("2026-01-05T14:30:00Z") }

  @Test("Day words resolve to midnight and are date-only")
  func dayWords() {
    let today = DateParsing.parseUserDateWithMetadata("today", now: now, calendar: calendar)
    #expect(today?.date == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(today?.isDateOnly == true)

    #expect(
      DateParsing.parseUserDate("tomorrow", now: now, calendar: calendar) == Fixture.date("2026-01-06T00:00:00Z"))
    #expect(
      DateParsing.parseUserDate("yesterday", now: now, calendar: calendar) == Fixture.date("2026-01-04T00:00:00Z"))
  }

  @Test("now keeps the current instant")
  func nowKeyword() {
    let parsed = DateParsing.parseUserDateWithMetadata("now", now: now, calendar: calendar)
    #expect(parsed?.date == now)
    #expect(parsed?.isDateOnly == false)
  }

  @Test("Day words combine with a time of day")
  func dayWordWithTime() {
    #expect(
      DateParsing.parseUserDate("tomorrow 9am", now: now, calendar: calendar)
        == Fixture.date("2026-01-06T09:00:00Z"))
    #expect(
      DateParsing.parseUserDate("today 14:45", now: now, calendar: calendar)
        == Fixture.date("2026-01-05T14:45:00Z"))
  }

  @Test("Weekday names resolve to the next matching day")
  func weekdays() {
    // now is Monday 2026-01-05.
    #expect(DateParsing.parseUserDate("monday", now: now, calendar: calendar) == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(
      DateParsing.parseUserDate("next monday", now: now, calendar: calendar) == Fixture.date("2026-01-12T00:00:00Z"))
    #expect(DateParsing.parseUserDate("fri", now: now, calendar: calendar) == Fixture.date("2026-01-09T00:00:00Z"))
    #expect(
      DateParsing.parseUserDate("wednesday 17:30", now: now, calendar: calendar)
        == Fixture.date("2026-01-07T17:30:00Z"))
  }

  @Test("next with a day word jumps a full week")
  func nextDayWord() {
    #expect(
      DateParsing.parseUserDate("next tomorrow", now: now, calendar: calendar)
        == Fixture.date("2026-01-13T00:00:00Z"))
  }

  @Test("Bare times anchor to today")
  func bareTime() {
    #expect(DateParsing.parseUserDate("16:00", now: now, calendar: calendar) == Fixture.date("2026-01-05T16:00:00Z"))
    #expect(DateParsing.parseUserDate("4pm", now: now, calendar: calendar) == Fixture.date("2026-01-05T16:00:00Z"))
    #expect(DateParsing.parseUserDate("12am", now: now, calendar: calendar) == Fixture.date("2026-01-05T00:00:00Z"))
    #expect(DateParsing.parseUserDate("12pm", now: now, calendar: calendar) == Fixture.date("2026-01-05T12:00:00Z"))
  }

  @Test("Relative offsets shift from now")
  func relativeOffsets() {
    #expect(DateParsing.parseUserDate("+2h", now: now, calendar: calendar) == now.addingTimeInterval(7200))
    #expect(DateParsing.parseUserDate("-30m", now: now, calendar: calendar) == now.addingTimeInterval(-1800))
    #expect(DateParsing.parseUserDate("+1h30m", now: now, calendar: calendar) == now.addingTimeInterval(5400))
  }

  @Test("ISO 8601 with a zone parses exactly")
  func isoDates() throws {
    #expect(DateParsing.parseUserDate("2026-03-04T12:34:56Z") == Fixture.date("2026-03-04T12:34:56Z"))
    let fractional = try #require(DateParsing.parseUserDate("2026-03-04T12:34:56.789Z"))
    #expect(abs(fractional.timeIntervalSince(Fixture.date("2026-03-04T12:34:56Z")) - 0.789) < 0.001)
  }

  @Test("Date-only inputs report isDateOnly")
  func dateOnlyDetection() {
    #expect(DateParsing.parseUserDateWithMetadata("2026-03-04")?.isDateOnly == true)
    #expect(DateParsing.parseUserDateWithMetadata("2026-03-04 09:00")?.isDateOnly == false)
    #expect(DateParsing.parseUserDateWithMetadata("03/04/2026")?.isDateOnly == true)
  }

  @Test("Date plus loose time combines both halves")
  func datePlusLooseTime() {
    let parsed = DateParsing.parseUserDateWithMetadata("2026-03-04 9am")
    #expect(parsed?.isDateOnly == false)
    let components = Calendar.current.dateComponents([.year, .month, .day, .hour], from: parsed!.date)
    #expect(components.year == 2026)
    #expect(components.month == 3)
    #expect(components.day == 4)
    #expect(components.hour == 9)
  }

  @Test("Invalid inputs return nil")
  func invalidInputs() {
    #expect(DateParsing.parseUserDate("") == nil)
    #expect(DateParsing.parseUserDate("   ") == nil)
    #expect(DateParsing.parseUserDate("someday") == nil)
    #expect(DateParsing.parseUserDate("2026-13-45") == nil)
    #expect(DateParsing.parseUserDate("tomorrow banana") == nil)
    #expect(DateParsing.parseUserDate("+") == nil)
  }

  @Test("Time-of-day parsing needs a colon or meridiem")
  func timeOfDayRules() {
    #expect(DateParsing.parseTimeOfDay("9") == nil)
    #expect(DateParsing.parseTimeOfDay("2026") == nil)
    #expect(DateParsing.parseTimeOfDay("9:30") == TimeOfDay(hour: 9, minute: 30))
    #expect(DateParsing.parseTimeOfDay("9 pm") == TimeOfDay(hour: 21, minute: 0))
    #expect(DateParsing.parseTimeOfDay("23:59") == TimeOfDay(hour: 23, minute: 59))
    #expect(DateParsing.parseTimeOfDay("24:00") == nil)
    #expect(DateParsing.parseTimeOfDay("13pm") == nil)
    #expect(DateParsing.parseTimeOfDay("9:75") == nil)
    #expect(DateParsing.parseTimeOfDay("") == nil)
  }

  @Test("Formatters produce stable machine-readable strings")
  func formatting() {
    let date = Fixture.date("2026-01-05T09:00:00Z")
    #expect(DateParsing.isoString(date) == "2026-01-05T09:00:00Z")
    #expect(DateParsing.dateOnlyString(date, calendar: calendar) == "2026-01-05")
    #expect(!DateParsing.formatDisplay(date, calendar: calendar).isEmpty)
    #expect(!DateParsing.formatTime(date, calendar: calendar).isEmpty)
    #expect(!DateParsing.formatDayHeading(date, calendar: calendar).isEmpty)
  }
}
