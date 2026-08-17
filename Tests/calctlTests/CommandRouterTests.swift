import Foundation
import Testing

@testable import calctl

@MainActor
struct CommandRouterTests {
  private let commandNames: Set<String> = [
    "show", "calendars", "search", "info", "add", "edit", "delete", "status", "authorize", "doctor", "export",
    "link", "open", "completion",
  ]

  @Test("Aliases map to canonical command names")
  func aliases() {
    #expect(CommandRouter.applyAliases(["calctl", "ls"])[1] == "calendars")
    #expect(CommandRouter.applyAliases(["calctl", "cals"])[1] == "calendars")
    #expect(CommandRouter.applyAliases(["calctl", "cal"])[1] == "calendars")
    #expect(CommandRouter.applyAliases(["calctl", "list"])[1] == "calendars")
    #expect(CommandRouter.applyAliases(["calctl", "rm", "1"])[1] == "delete")
    #expect(CommandRouter.applyAliases(["calctl", "new"])[1] == "add")
    #expect(CommandRouter.applyAliases(["calctl", "create"])[1] == "add")
    #expect(CommandRouter.applyAliases(["calctl", "agenda"])[1] == "show")
    #expect(CommandRouter.applyAliases(["calctl", "find", "x"])[1] == "search")
  }

  @Test("Non-alias tokens and short argv are untouched")
  func aliasPassthrough() {
    #expect(CommandRouter.applyAliases(["calctl", "show"]) == ["calctl", "show"])
    #expect(CommandRouter.applyAliases(["calctl"]) == ["calctl"])
    #expect(CommandRouter.applyAliases([]) == [])
  }

  @Test("Filter tokens get an implicit show")
  func implicitShow() {
    #expect(
      CommandRouter.rewriteImplicitShow(["calctl", "today"], commandNames: commandNames)
        == ["calctl", "show", "today"])
    #expect(
      CommandRouter.rewriteImplicitShow(["calctl", "2026-01-05"], commandNames: commandNames)
        == ["calctl", "show", "2026-01-05"])
    #expect(
      CommandRouter.rewriteImplicitShow(["calctl", "next-week", "--json"], commandNames: commandNames)
        == ["calctl", "show", "next-week", "--json"])
  }

  @Test("Real commands, options, and unknown words are left alone")
  func implicitShowPassthrough() {
    for argv in [
      ["calctl", "show", "today"],
      ["calctl", "add", "Thing"],
      ["calctl", "--json"],
      ["calctl", "gibberish"],
      ["calctl"],
    ] {
      #expect(CommandRouter.rewriteImplicitShow(argv, commandNames: commandNames) == argv)
    }
  }

  @Test("The router registers every command exactly once")
  func specRegistration() {
    let router = CommandRouter()
    #expect(Set(router.specs.map(\.name)) == commandNames)
    #expect(router.specs.count == commandNames.count)
    #expect(router.rootName == "calctl")
    #expect(!router.version.isEmpty)
  }

  @Test("Every alias points at a real command")
  func aliasTargetsExist() {
    #expect(Set(CommandRouter.aliases.values).isSubset(of: commandNames))
    #expect(Set(CommandRouter.aliases.keys).isDisjoint(with: commandNames))
  }

  @Test("Completion scripts list the registered commands")
  func completionCoverage() {
    #expect(Set(CompletionCommand.commands) == commandNames)
    #expect(CompletionCommand.zsh().contains("#compdef calctl"))
    #expect(CompletionCommand.bash().contains("complete -F _calctl_completion calctl"))
  }
}
