import AppKit
import CalCore
import Commander
import Foundation

enum OpenCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "open",
      abstract: "Show upcoming events or open Calendar.app",
      discussion: "Without an ID or --app, shows upcoming events the same way `show upcoming` does.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "id", help: "Index, ID prefix, or event identifier", isOptional: true)
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions(),
          flags: [
            .make(label: "app", names: [.long("app")], help: "Open Calendar.app")
          ]
        )
      ),
      usageExamples: [
        "calctl open",
        "calctl open 1",
        "calctl open --calendar Work",
        "calctl open --app",
      ]
    ) { values, runtime in
      let target = try CommandHelpers.calendarTarget(from: values)

      if shouldShowUpcoming(id: values.argument(0), app: values.flag("app")) {
        let interval = try CommandHelpers.resolveInterval(from: values, filterToken: nil, defaultFilter: .upcoming)
        let store = CalendarStore()
        try await store.requestAccess()
        let events = try await store.events(in: interval, matching: target)
        OutputRenderer.printEvents(events, interval: interval, format: runtime.outputFormat)
        return
      }

      let url: URL
      if values.argument(0) != nil {
        guard let parsed = URL(string: try await LinkCommand.resolve(values: values).url) else {
          throw CalCoreError.operationFailed("Invalid Calendar URL")
        }
        url = parsed
      } else {
        url = EventLinks.calendarApp
      }

      guard NSWorkspace.shared.open(url) else {
        throw CalCoreError.operationFailed("Could not open \(url.absoluteString)")
      }
      if runtime.outputFormat == .json {
        OutputRenderer.printJSON(["opened": url.absoluteString])
      } else if runtime.outputFormat != .quiet {
        Swift.print("Opened \(url.absoluteString)")
      }
    }
  }

  static func shouldShowUpcoming(id: String?, app: Bool) -> Bool {
    id == nil && !app
  }
}
