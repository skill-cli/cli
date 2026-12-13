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
      revision: "40fe16f5529325c60c41270ba6ff535f31ad0308"),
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
