import EventKit
import Foundation
import Testing

@testable import CalCore

@MainActor
struct AuthorizationStatusTests {
  @Test("EventKit statuses map to CalCore statuses")
  func mapping() {
    #expect(CalendarAuthorizationStatus(eventKitStatus: .notDetermined) == .notDetermined)
    #expect(CalendarAuthorizationStatus(eventKitStatus: .restricted) == .restricted)
    #expect(CalendarAuthorizationStatus(eventKitStatus: .denied) == .denied)
    #expect(CalendarAuthorizationStatus(eventKitStatus: .writeOnly) == .writeOnly)
    #expect(CalendarAuthorizationStatus(eventKitStatus: .fullAccess) == .fullAccess)
  }

  @Test("Only full access counts as authorized")
  func authorization() {
    #expect(CalendarAuthorizationStatus.fullAccess.isAuthorized)
    for status in [
      CalendarAuthorizationStatus.notDetermined, .restricted, .denied, .writeOnly,
    ] {
      #expect(!status.isAuthorized)
    }
  }

  @Test("Statuses have stable raw values and display names")
  func naming() {
    #expect(CalendarAuthorizationStatus.notDetermined.rawValue == "not-determined")
    #expect(CalendarAuthorizationStatus.writeOnly.rawValue == "write-only")
    #expect(CalendarAuthorizationStatus.fullAccess.rawValue == "full-access")
    for status in [
      CalendarAuthorizationStatus.notDetermined, .restricted, .denied, .writeOnly, .fullAccess,
    ] {
      #expect(!status.displayName.isEmpty)
    }
  }
}
