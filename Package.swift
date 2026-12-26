// swift-tools-version: 6.3

import PackageDescription

let package = Package(
  name: "skill-cli",
  platforms: [.macOS(.v15)],
  products: [.executable(name: "skill", targets: ["CLI"])],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.7.0"),
    .package(path: "../core"),
  ],
  targets: [
    .executableTarget(
      name: "CLI",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "KagomeCore", package: "core"),
        .product(name: "KagomeManifest", package: "core"),
        .product(name: "KagomePaths", package: "core"),
        .product(name: "KagomeSkills", package: "core"),
        .product(name: "KagomeUpdates", package: "core"),
      ]),
    .testTarget(
      name: "CLITests",
      dependencies: [
        "CLI",
        .product(name: "KagomeCore", package: "core"),
        .product(name: "KagomeManifest", package: "core"),
        .product(name: "KagomeInstructions", package: "core"),
        .product(name: "KagomeUpdates", package: "core"),
      ]),
  ],
  swiftLanguageModes: [.v6]
)
