import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct HelpPrinterTests {
  private let router = CommandRouter()

  @Test("Root help lists the version and every command")
  func rootHelp() {
    let lines = HelpPrinter.renderRoot(version: "1.2.3", rootName: "calctl", commands: router.specs)
    #expect(lines.first == "calctl 1.2.3")
    #expect(lines.contains(HelpPrinter.rootAbstract))
    for spec in router.specs {
      #expect(lines.contains { $0.hasPrefix("  \(spec.name)\t") })
    }
  }

  @Test("Command help renders usage, arguments, options, and examples")
  func commandHelp() throws {
    let spec = try #require(router.specs.first { $0.name == "add" })
    let lines = HelpPrinter.renderCommand(rootName: "calctl", spec: spec)

    #expect(lines.first == "calctl add")
    #expect(lines.contains("Usage:"))
    #expect(lines.contains("  calctl add [title] [options]"))
    #expect(lines.contains("Arguments:"))
    #expect(lines.contains("Options:"))
    #expect(lines.contains("Examples:"))
    #expect(lines.contains { $0.contains("-s, --start, --at <value>") })
    #expect(lines.contains { $0.contains("--all-day") && !$0.contains("<value>") })
  }

  @Test("Commands without arguments omit the arguments block")
  func argumentlessCommandHelp() throws {
    let spec = try #require(router.specs.first { $0.name == "status" })
    let lines = HelpPrinter.renderCommand(rootName: "calctl", spec: spec)
    #expect(!lines.contains("Arguments:"))
    #expect(lines.contains("  calctl status [options]"))
  }

  @Test("Required arguments render inside angle brackets")
  func requiredArguments() throws {
    let spec = try #require(router.specs.first { $0.name == "edit" })
    let lines = HelpPrinter.renderCommand(rootName: "calctl", spec: spec)
    #expect(lines.contains("  calctl edit <id> [options]"))
  }

  @Test("Every command carries an abstract and usage examples")
  func specMetadata() {
    for spec in router.specs {
      #expect(!spec.abstract.isEmpty)
      #expect(!spec.usageExamples.isEmpty)
      #expect(spec.descriptor.name == spec.name)
      #expect(spec.signature.flags.contains { $0.label == "jsonOutput" })
    }
  }

  @Test("Permission guidance is tailored to the status")
  func permissionGuidance() {
    #expect(PermissionsHelp.guidanceLines(for: .fullAccess).isEmpty)
    #expect(PermissionsHelp.guidanceLines(for: .notDetermined).contains { $0.contains("calctl authorize") })
    #expect(PermissionsHelp.guidanceLines(for: .denied).contains { $0.contains(PermissionsHelp.settingsPath) })
    #expect(PermissionsHelp.guidanceLines(for: .restricted).contains { $0.contains("osascript") })
    #expect(PermissionsHelp.guidanceLines(for: .writeOnly).contains { $0.contains("Full Access") })
  }

  @Test("Argument decoding helpers read parsed values")
  func parsedValueHelpers() throws {
    let values = Values.make(
      positional: ["one", "two"], options: ["calendar": ["Work", "Home"]], flags: ["force"])
    #expect(values.argument(0) == "one")
    #expect(values.argument(5) == nil)
    #expect(values.option("calendar") == "Home")
    #expect(values.optionValues("calendar") == ["Work", "Home"])
    #expect(values.optionValues("missing").isEmpty)
    #expect(values.flag("force"))
    #expect(!values.flag("dryRun"))
    #expect(try values.optionRequired("calendar") == "Home")
    #expect(throws: ParsedValuesError.self) { _ = try values.optionRequired("missing") }
  }

  @Test("Parsed value errors describe themselves")
  func parsedValueErrors() {
    #expect(ParsedValuesError.missingOption("calendar").description == "Missing required option: --calendar")
    #expect(ParsedValuesError.invalidOption("days").description == "Invalid value for option: --days")
    #expect(ParsedValuesError.missingArgument("id").errorDescription == "Missing required argument: id")
  }
}
