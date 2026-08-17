import CalCore
import Commander
import Foundation

enum StatusCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "status",
      abstract: "Show Calendar authorization status",
      discussion: "Reports the current Calendar permission state without prompting.",
      signature: CommandSignatures.withRuntimeFlags(CommandSignature()),
      usageExamples: [
        "calctl status",
        "calctl status --json",
        "calctl status --plain",
      ]
    ) { _, runtime in
      let status = CalendarStore.authorizationStatus()
      OutputRenderer.printAuthorizationStatus(status, format: runtime.outputFormat)
      if runtime.outputFormat == .standard, !status.isAuthorized {
        for line in PermissionsHelp.guidanceLines(for: status) {
          Swift.print(line)
        }
      }
    }
  }
}
