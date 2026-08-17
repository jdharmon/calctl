// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "calctl",
  platforms: [.macOS(.v14)],
  products: [
    .library(name: "CalCore", targets: ["CalCore"]),
    .executable(name: "calctl", targets: ["calctl"]),
  ],
  dependencies: [
    .package(url: "https://github.com/steipete/Commander.git", from: "0.2.0")
  ],
  targets: [
    .target(
      name: "CalCore",
      dependencies: [],
      linkerSettings: [
        .linkedFramework("EventKit")
      ]
    ),
    .executableTarget(
      name: "calctl",
      dependencies: [
        "CalCore",
        .product(name: "Commander", package: "Commander"),
      ],
      exclude: [
        "Resources/Info.plist"
      ],
      linkerSettings: [
        .unsafeFlags([
          "-Xlinker", "-sectcreate",
          "-Xlinker", "__TEXT",
          "-Xlinker", "__info_plist",
          "-Xlinker", "Sources/calctl/Resources/Info.plist",
        ])
      ]
    ),
    .testTarget(
      name: "CalCoreTests",
      dependencies: [
        "CalCore"
      ]
    ),
    .testTarget(
      name: "calctlTests",
      dependencies: [
        "calctl",
        "CalCore",
      ]
    ),
  ],
  swiftLanguageModes: [.v6]
)
