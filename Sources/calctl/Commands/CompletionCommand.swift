import CalCore
import Commander
import Foundation

enum CompletionCommand {
  static var spec: CommandSpec {
    CommandSpec(
      name: "completion",
      abstract: "Generate shell completion",
      discussion: "Prints a generated completion script.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: "shell", help: "zsh|bash", isOptional: true)
          ]
        )
      ),
      usageExamples: [
        "calctl completion zsh",
        "calctl completion bash",
      ]
    ) { values, _ in
      switch values.argument(0) ?? "zsh" {
      case "zsh":
        Swift.print(zsh())
      case "bash":
        Swift.print(bash())
      case let shell:
        throw CalCoreError.operationFailed("Unsupported shell: \(shell) (use zsh|bash)")
      }
    }
  }

  static let commands = [
    "show", "calendars", "search", "info", "add", "edit", "delete", "status", "authorize", "doctor", "export",
    "link", "open", "completion",
  ]

  static func zsh() -> String {
    """
    #compdef calctl
    _calctl() {
      local -a commands
      commands=(\(commands.map { "'\($0):calctl \($0)'" }.joined(separator: " ")))
      if (( CURRENT == 2 )); then
        _describe 'command' commands
      else
        _arguments '*:argument:_files'
      fi
    }
    _calctl "$@"
    """
  }

  static func bash() -> String {
    """
    _calctl_completion() {
      local cur="${COMP_WORDS[COMP_CWORD]}"
      if [ "$COMP_CWORD" -eq 1 ]; then
        COMPREPLY=( $(compgen -W "\(commands.joined(separator: " "))" -- "$cur") )
      fi
    }
    complete -F _calctl_completion calctl
    """
  }
}
