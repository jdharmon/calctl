import CalCore
import Commander
import Foundation

struct CommandRouter {
  let rootName = "calctl"
  let version: String
  let specs: [CommandSpec]
  let program: Program

  init() {
    self.version = CommandRouter.resolveVersion()
    self.specs = [
      ShowCommand.spec,
      CalendarsCommand.spec,
      SearchCommand.spec,
      InfoCommand.spec,
      AddCommand.spec,
      EditCommand.spec,
      DeleteCommand.spec,
      StatusCommand.spec,
      AuthorizeCommand.spec,
      DoctorCommand.spec,
      ExportCommand.spec,
      LinkCommand.spec,
      OpenCommand.spec,
      CompletionCommand.spec,
    ]
    let descriptor = CommandDescriptor(
      name: rootName,
      abstract: HelpPrinter.rootAbstract,
      discussion: nil,
      signature: CommandSignature(),
      subcommands: specs.map { $0.descriptor },
      defaultSubcommandName: "show"
    )
    self.program = Program(descriptors: [descriptor])
  }

  /// Command aliases, mapped to their canonical command name.
  static let aliases: [String: String] = [
    "agenda": "show",
    "cal": "calendars",
    "cals": "calendars",
    "list": "calendars",
    "ls": "calendars",
    "new": "add",
    "create": "add",
    "rm": "delete",
    "find": "search",
  ]

  func run() async -> Int32 {
    await run(argv: CommandLine.arguments)
  }

  func run(argv: [String]) async -> Int32 {
    var argv = normalizeArguments(argv)
    argv = Self.applyAliases(argv)

    if argv.contains("--version") || argv.contains("-V") {
      Swift.print(version)
      return 0
    }

    if argv.contains("--help") || argv.contains("-h") {
      printHelp(for: argv)
      return 0
    }

    argv = rewriteImplicitShow(argv)

    do {
      let invocation = try program.resolve(argv: argv)
      guard let commandName = invocation.path.last,
        let spec = specs.first(where: { $0.name == commandName })
      else {
        Console.printError("Unknown command")
        HelpPrinter.printRoot(version: version, rootName: rootName, commands: specs)
        return 1
      }
      let runtime = RuntimeOptions(parsedValues: invocation.parsedValues)
      do {
        try runtime.validate()
        try await spec.run(invocation.parsedValues, runtime)
        return 0
      } catch {
        Console.printError(error.localizedDescription)
        return 1
      }
    } catch let error as CommanderProgramError {
      Console.printError(error.description)
      if case .missingSubcommand = error {
        HelpPrinter.printRoot(version: version, rootName: rootName, commands: specs)
      }
      return 1
    } catch {
      Console.printError(error.localizedDescription)
      return 1
    }
  }

  /// The router matches `argv[0]` against the root descriptor, so a renamed or
  /// path-qualified executable still resolves.
  private func normalizeArguments(_ argv: [String]) -> [String] {
    guard !argv.isEmpty else { return [rootName] }
    var copy = argv
    copy[0] = rootName
    return copy
  }

  static func applyAliases(_ argv: [String]) -> [String] {
    guard argv.count >= 2, let canonical = aliases[argv[1]] else { return argv }
    var copy = argv
    copy[1] = canonical
    return copy
  }

  func rewriteImplicitShow(_ argv: [String]) -> [String] {
    Self.rewriteImplicitShow(argv, commandNames: Set(specs.map { $0.name }))
  }

  static func rewriteImplicitShow(_ argv: [String], commandNames: Set<String>) -> [String] {
    guard argv.count >= 2 else { return argv }
    let token = argv[1]
    if token.hasPrefix("-") || commandNames.contains(token) {
      return argv
    }
    guard EventFiltering.parse(token) != nil else { return argv }
    var copy = argv
    copy.insert("show", at: 1)
    return copy
  }

  private func printHelp(for argv: [String]) {
    let path = helpPath(from: argv)
    if path.count <= 1 {
      HelpPrinter.printRoot(version: version, rootName: rootName, commands: specs)
      return
    }
    if let spec = specs.first(where: { $0.name == path[1] }) {
      HelpPrinter.printCommand(rootName: rootName, spec: spec)
    } else {
      HelpPrinter.printRoot(version: version, rootName: rootName, commands: specs)
    }
  }

  private func helpPath(from argv: [String]) -> [String] {
    var path: [String] = []
    for token in argv {
      if token == "--help" || token == "-h" { continue }
      if token.hasPrefix("-") { break }
      path.append(token)
    }
    return path
  }

  private static func resolveVersion() -> String {
    if let envVersion = ProcessInfo.processInfo.environment["CALCTL_VERSION"], !envVersion.isEmpty {
      return envVersion
    }
    return CalctlVersion.current
  }
}
