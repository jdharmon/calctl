import CalCore
import Foundation
import Testing

@testable import calctl

@MainActor
struct ExportCommandTests {
  @Test("Runtime output flags win over --export-format")
  func runtimeFormatsWin() throws {
    #expect(try ExportCommand.outputMode(exportFormat: "csv", runtimeFormat: .json) == .json)
    #expect(try ExportCommand.outputMode(exportFormat: "csv", runtimeFormat: .plain) == .rendered(.plain))
    #expect(try ExportCommand.outputMode(exportFormat: nil, runtimeFormat: .table) == .rendered(.table))
    #expect(try ExportCommand.outputMode(exportFormat: nil, runtimeFormat: .quiet) == .rendered(.quiet))
  }

  @Test("Export formats parse, defaulting to JSON")
  func exportFormats() throws {
    #expect(try ExportCommand.outputMode(exportFormat: nil, runtimeFormat: .standard) == .json)
    #expect(try ExportCommand.outputMode(exportFormat: "json", runtimeFormat: .standard) == .json)
    #expect(try ExportCommand.outputMode(exportFormat: "CSV", runtimeFormat: .standard) == .csv)
    #expect(try ExportCommand.outputMode(exportFormat: "ics", runtimeFormat: .standard) == .ics)
    #expect(try ExportCommand.outputMode(exportFormat: "ical", runtimeFormat: .standard) == .ics)
    #expect(throws: CalCoreError.self) {
      _ = try ExportCommand.outputMode(exportFormat: "yaml", runtimeFormat: .standard)
    }
  }

  @Test("CSV fields that look like formulas are neutralized")
  func formulaNeutralization() {
    #expect(ExportCommand.neutralizeSpreadsheetFormula("=SUM(A1)") == "'=SUM(A1)")
    #expect(ExportCommand.neutralizeSpreadsheetFormula("  @cmd") == "'  @cmd")
    #expect(ExportCommand.neutralizeSpreadsheetFormula("+1") == "'+1")
    #expect(ExportCommand.neutralizeSpreadsheetFormula("-1") == "'-1")
    #expect(ExportCommand.neutralizeSpreadsheetFormula("Standup") == "Standup")
    #expect(ExportCommand.neutralizeSpreadsheetFormula("") == "")
  }
}
