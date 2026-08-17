import Foundation
import Testing

@testable import CalCore

@MainActor
struct DurationParsingTests {
  @Test("Bare numbers are minutes")
  func bareNumbers() {
    #expect(DurationParsing.parse("90") == 5400)
    #expect(DurationParsing.parse("0.5") == 30)
  }

  @Test("Unit suffixes and combinations parse")
  func units() {
    #expect(DurationParsing.parse("30s") == 30)
    #expect(DurationParsing.parse("45m") == 2700)
    #expect(DurationParsing.parse("2h") == 7200)
    #expect(DurationParsing.parse("1h30m") == 5400)
    #expect(DurationParsing.parse("1.5h") == 5400)
    #expect(DurationParsing.parse("2d") == 172_800)
    #expect(DurationParsing.parse("1w") == 604_800)
    #expect(DurationParsing.parse("1D") == 86_400)
  }

  @Test("Malformed durations return nil")
  func invalid() {
    #expect(DurationParsing.parse("") == nil)
    #expect(DurationParsing.parse("abc") == nil)
    #expect(DurationParsing.parse("10x") == nil)
    #expect(DurationParsing.parse("h") == nil)
    #expect(DurationParsing.parse("1h30") == nil)
  }

  @Test("Alarm offsets default to firing before the event")
  func alarmOffsets() {
    #expect(DurationParsing.parseAlarmOffset("15m") == -900)
    #expect(DurationParsing.parseAlarmOffset("-15m") == -900)
    #expect(DurationParsing.parseAlarmOffset("+15m") == 900)
    #expect(DurationParsing.parseAlarmOffset("1h") == -3600)
    #expect(DurationParsing.parseAlarmOffset("nope") == nil)
    #expect(DurationParsing.parseAlarmOffset("") == nil)
  }

  @Test("Compact formatting reads naturally")
  func compactFormatting() {
    #expect(DurationFormatting.compact(0) == "0m")
    #expect(DurationFormatting.compact(45) == "45s")
    #expect(DurationFormatting.compact(900) == "15m")
    #expect(DurationFormatting.compact(3600) == "1h")
    #expect(DurationFormatting.compact(5400) == "1h 30m")
    #expect(DurationFormatting.compact(183_600) == "2d 3h")
  }
}
