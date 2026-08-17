import CalCore
import Commander
import Foundation

struct LinkResult: Codable, Sendable, Equatable {
  let kind: String
  let id: String
  let title: String
  let url: String
}

enum LinkCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "link",
      abstract: "Print a Calendar.app deep link",
      discussion: """
        Prints a best-effort Calendar URL for an event. Apple does not document
        these URLs, so they may stop working in a future macOS release.
        """,
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "id", help: "Index, ID prefix, or event identifier", isOptional: true)
          ],
          options: CommandSignatures.calendarOptions() + CommandSignatures.rangeOptions()
        )
      ),
      usageExamples: [
        "calctl link 1",
        "calctl link 4A83 --json",
      ]
    ) { values, runtime in
      let result = try await resolve(values: values)
      print(result, format: runtime.outputFormat)
    }
  }

  static func resolve(values: ParsedValues) async throws -> LinkResult {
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

    return LinkResult(
      kind: "event",
      id: event.id,
      title: event.title,
      url: EventLinks.eventURL(id: event.id, occurrenceDate: event.startDate).absoluteString
    )
  }

  static func print(_ result: LinkResult, format: OutputFormat) {
    switch format {
    case .json:
      OutputRenderer.printJSON(result)
    case .standard, .table, .plain, .quiet:
      Swift.print(result.url)
    }
  }
}
