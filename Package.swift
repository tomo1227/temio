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
    .executableTarget(name: "TemioApp", dependencies: ["TemioCore"]),
    .testTarget(name: "TemioCoreTests", dependencies: ["TemioCore"]),
  ]
)
