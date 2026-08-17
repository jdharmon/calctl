import Foundation
import Testing

@testable import CalCore

@MainActor
struct ErrorsTests {
  @Test("Every error case has a non-empty description")
  func descriptions() {
    let errors: [CalCoreError] = [
      .accessDenied,
      .writeOnlyAccess,
      .calendarNotFound("Work"),
      .ambiguousCalendar("Work", matches: ["Work (A)", "Work (B)"]),
      .calendarNotWritable("Birthdays"),
      .eventNotFound("ABCD"),
      .ambiguousIdentifier("AB", matches: ["A", "B"]),
      .invalidIdentifier("!"),
      .invalidDate("nope"),
      .invalidDuration("nope"),
      .invalidRange("bad range"),
      .unsupported("not supported"),
      .operationFailed("boom"),
    ]
    for error in errors {
      #expect(error.errorDescription?.isEmpty == false)
    }
  }

  @Test("Permission errors point at the right settings pane")
  func permissionGuidance() {
    #expect(CalCoreError.accessDenied.errorDescription?.contains("Privacy & Security > Calendars") == true)
    #expect(CalCoreError.writeOnlyAccess.errorDescription?.contains("Full Access") == true)
  }

  @Test("Errors compare by value")
  func equality() {
    #expect(CalCoreError.eventNotFound("A") == CalCoreError.eventNotFound("A"))
    #expect(CalCoreError.eventNotFound("A") != CalCoreError.eventNotFound("B"))
  }
}
