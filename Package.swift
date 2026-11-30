// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "Temio",
  defaultLocalization: "ja",
  platforms: [.iOS(.v27), .macOS(.v27)],
  products: [
    .library(name: "TemioCore", targets: ["TemioCore"])
  ],
  targets: [
    .target(name: "TemioCore"),
    .target(
      name: "Temio",
      dependencies: ["TemioCore"],
      path: "Temio",
      sources: ["Features", "DesignSystem", "TemioApp.swift", "TemioServiceEnvironment.swift"]
    ),
    .testTarget(name: "TemioCoreTests", dependencies: ["TemioCore"]),
  ]
)
