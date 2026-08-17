import CalCore
import Commander
import Foundation

enum InfoCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "info",
      abstract: "Show event details",
      discussion: "Use an index from the default show view, an ID prefix, or a full event identifier.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "id", help: "Index, ID prefix, or event identifier", isOptional: false)
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions()
        )
      ),
      usageExamples: [
        "calctl info 1",
        "calctl info 4A83",
        "calctl info 4A83 --json",
      ]
    ) { values, runtime in
      guard let input = values.argument(0) else {
        throw ParsedValuesError.missingArgument("id")
      }

      let store = CalendarStore()
      try await store.requestAccess()
      let event = try await EventLookup.resolveOne(
        input: input,
        store: store,
        values: values,
        scope: try CommandHelpers.calendarTarget(from: values)
      )
      OutputRenderer.printEventDetail(event, format: runtime.outputFormat)
    }
  }
}
