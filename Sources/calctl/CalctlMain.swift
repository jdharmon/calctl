import Foundation

@main
enum CalctlMain {
  static func main() async {
    let code = await CommandRouter().run()
    exit(code)
  }
}
