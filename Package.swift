// swift-tools-version: 6.3

import PackageDescription

let package = Package(
  name: "skill-cli",
  platforms: [.macOS(.v15)],
  products: [.executable(name: "skill", targets: ["CLI"])],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.7.0"),
    .package(
      url: "https://github.com/agents-tools/agents-core.git",
      "0.3.8"..<"0.4.0"),
  ],
  targets: [
    .executableTarget(
      name: "CLI",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "AgentsCore", package: "agents-core"),
        .product(name: "AgentsManifest", package: "agents-core"),
        .product(name: "AgentsSkills", package: "agents-core"),
        .product(name: "AgentsUpdates", package: "agents-core"),
      ]),
    .testTarget(
      name: "CLITests",
      dependencies: [
        "CLI",
        .product(name: "AgentsCore", package: "agents-core"),
        .product(name: "AgentsManifest", package: "agents-core"),
        .product(name: "AgentsInstructions", package: "agents-core"),
        .product(name: "AgentsUpdates", package: "agents-core"),
      ]),
  ],
  swiftLanguageModes: [.v6]
)
