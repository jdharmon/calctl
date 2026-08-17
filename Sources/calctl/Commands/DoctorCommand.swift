import CalCore
import Commander
import Foundation

struct DoctorReport: Codable, Sendable, Equatable {
  let authorization: AuthorizationSummary
  let executable: String
  let shell: String?
  let calendarCount: Int
  let writableCalendarCount: Int
  let defaultCalendar: String?
  let sources: [String]
  let agentNotes: [String]
}

enum DoctorCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "doctor",
      abstract: "Diagnose setup and permissions",
      discussion: "Reports Calendar authorization plus what this process can actually see.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          flags: [
            .make(label: "forAgent", names: [.long("for-agent")], help: "Include agent-focused TCC notes")
          ]
        )
      ),
      usageExamples: [
        "calctl doctor",
        "calctl doctor --for-agent --json",
      ]
    ) { values, runtime in
      let status = CalendarStore.authorizationStatus()
      let report = await buildReport(status: status, includeNotes: values.flag("forAgent"))

      switch runtime.outputFormat {
      case .json:
        OutputRenderer.printJSON(report)
      case .plain, .quiet:
        Swift.print(status.rawValue)
      case .standard, .table:
        printStandard(report, status: status)
      }
    }
  }

  private static func buildReport(
    status: CalendarAuthorizationStatus,
    includeNotes: Bool
  ) async -> DoctorReport {
    var calendars: [CalendarInfo] = []
    var defaultCalendar: String?
    var sources: [String] = []
    if status.isAuthorized {
      let store = CalendarStore()
      calendars = await store.calendars()
      defaultCalendar = await store.defaultCalendar()?.title
      sources = await store.sourceNames()
    }

    return DoctorReport(
      authorization: AuthorizationSummary(status: status.rawValue, authorized: status.isAuthorized),
      executable: CommandLine.arguments.first ?? "calctl",
      shell: ProcessInfo.processInfo.environment["SHELL"],
      calendarCount: calendars.count,
      writableCalendarCount: calendars.filter(\.allowsModifications).count,
      defaultCalendar: defaultCalendar,
      sources: sources,
      agentNotes: includeNotes ? PermissionsHelp.guidanceLines(for: status) : []
    )
  }

  private static func printStandard(_ report: DoctorReport, status: CalendarAuthorizationStatus) {
    Swift.print("Calendar access: \(status.displayName)")
    Swift.print("Executable: \(report.executable)")
    Swift.print("Calendars: \(report.calendarCount) (\(report.writableCalendarCount) writable)")
    Swift.print("Default calendar: \(report.defaultCalendar ?? "(none)")")
    if !report.sources.isEmpty {
      Swift.print("Sources: \(report.sources.joined(separator: ", "))")
    }
    for line in report.agentNotes {
      Swift.print(line)
    }
  }
}
