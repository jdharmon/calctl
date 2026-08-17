import CalCore
import Commander
import Foundation

enum AuthorizeCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "authorize",
      abstract: "Request Calendar access",
      discussion: "Triggers the Calendar permission prompt when available.",
      signature: CommandSignatures.withRuntimeFlags(CommandSignature()),
      usageExamples: [
        "calctl authorize",
        "calctl authorize --json",
        "calctl authorize --quiet",
      ]
    ) { _, runtime in
      let store = CalendarStore()
      let current = CalendarStore.authorizationStatus()
      let status = current == .notDetermined ? try await store.requestAuthorization() : current

      OutputRenderer.printAuthorizationStatus(status, format: runtime.outputFormat)

      switch status {
      case .fullAccess:
        return
      case .writeOnly:
        throw CalCoreError.writeOnlyAccess
      case .notDetermined, .denied, .restricted:
        throw CalCoreError.accessDenied
      }
    }
  }
}
