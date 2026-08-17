import CalCore
import Commander
import Foundation

enum DeleteCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "delete",
      abstract: "Delete calendar events",
      discussion: "Use indexes from the show output, ID prefixes, or full event identifiers.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "ids", help: "Indexes, ID prefixes, or event identifiers", isOptional: true)
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions() + [
            .make(label: "span", names: [.long("span")], help: "this|future (default: this)", parsing: .singleValue)
          ],
          flags: [
            .make(label: "dryRun", names: [.short("n"), .long("dry-run")], help: "Preview without changes"),
            .make(label: "force", names: [.short("f"), .long("force")], help: "Skip confirmation"),
          ]
        )
      ),
      usageExamples: [
        "calctl delete 1",
        "calctl delete 4A83 --force",
        "calctl delete 1 2 3 --force",
        "calctl delete 4A83 --span future",
      ]
    ) { values, runtime in
      let inputs = values.positional
      guard !inputs.isEmpty else {
        throw ParsedValuesError.missingArgument("ids")
      }

      let store = CalendarStore()
      try await store.requestAccess()
      let resolved = try await EventLookup.resolve(
        inputs: inputs,
        store: store,
        values: values,
        scope: try CommandHelpers.calendarTarget(from: values)
      )

      if values.flag("dryRun") {
        OutputRenderer.printSearchResults(resolved, format: runtime.outputFormat)
        return
      }

      let span = try CommandHelpers.parseSpan(values.option("span"))
      if !values.flag("force") && !runtime.noInput && Console.isTTY {
        let scope = span == .futureEvents ? " and later occurrences" : ""
        guard Console.confirm("Delete \(resolved.count) event(s)\(scope)?", defaultValue: false) else {
          return
        }
      }

      let count = try await store.deleteEvents(resolved.map(\.ref), span: span)
      OutputRenderer.printDeleteResult(count, format: runtime.outputFormat)
    }
  }
}
