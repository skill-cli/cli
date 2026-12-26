// swift-tools-version: 6.3

import PackageDescription

let package = Package(
  name: "skill-cli",
  platforms: [.macOS(.v15)],
  products: [.executable(name: "skill", targets: ["CLI"])],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.7.0"),
    .package(
      url: "https://github.com/kagome-sh/kagome-core.git",
      revision: "d4b49b389b49b7047f4e0851b01c8175a868f963"),
  ],
  targets: [
    .executableTarget(
      name: "CLI",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "KagomeCore", package: "kagome-core"),
        .product(name: "KagomeManifest", package: "kagome-core"),
        .product(name: "KagomePaths", package: "kagome-core"),
        .product(name: "KagomeSkills", package: "kagome-core"),
        .product(name: "KagomeUpdates", package: "kagome-core"),
      ]),
    .testTarget(
      name: "CLITests",
      dependencies: [
        "CLI",
        .product(name: "KagomeCore", package: "kagome-core"),
        .product(name: "KagomeManifest", package: "kagome-core"),
        .product(name: "KagomeInstructions", package: "kagome-core"),
        .product(name: "KagomeUpdates", package: "kagome-core"),
      ]),
  ],
  swiftLanguageModes: [.v6]
)
