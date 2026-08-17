import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct CalendarsCommandTests {
  @Test("Reads accept several calendar names")
  func multipleNamesForReads() throws {
    #expect(try CalendarsCommand.singleName(["Work", "Home"], forMutation: false) == "Work")
    #expect(CalendarsCommand.shouldReadMultiple(names: ["Work", "Home"], calendarID: nil, isMutation: false))
  }

  @Test("Mutations require exactly one calendar name")
  func singleNameForMutations() {
    #expect(throws: CalCoreError.self) {
      _ = try CalendarsCommand.singleName(["Work", "Home"], forMutation: true)
    }
    #expect(throws: ParsedValuesError.self) {
      _ = try CalendarsCommand.singleName([], forMutation: false)
    }
    #expect(!CalendarsCommand.shouldReadMultiple(names: ["Work", "Home"], calendarID: nil, isMutation: true))
  }

  @Test("A calendar ID always selects a single calendar")
  func calendarIDForcesSingle() {
    #expect(!CalendarsCommand.shouldReadMultiple(names: ["Work", "Home"], calendarID: "AAAA", isMutation: false))
    #expect(!CalendarsCommand.shouldReadMultiple(names: ["Work"], calendarID: nil, isMutation: false))
  }

  @Test("open shows upcoming events unless given an ID or --app")
  func openModes() {
    #expect(OpenCommand.shouldShowUpcoming(id: nil, app: false))
    #expect(!OpenCommand.shouldShowUpcoming(id: "1", app: false))
    #expect(!OpenCommand.shouldShowUpcoming(id: nil, app: true))
    #expect(!OpenCommand.shouldShowUpcoming(id: "1", app: true))
  }

  @Test("Link results serialize their URL")
  func linkResults() {
    let result = LinkResult(kind: "event", id: "A", title: "Standup", url: "ical://ekevent/A")
    #expect(result.kind == "event")
    #expect(result == LinkResult(kind: "event", id: "A", title: "Standup", url: "ical://ekevent/A"))
  }
}
