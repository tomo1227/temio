// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "Temio",
  defaultLocalization: "en",
  platforms: [.macOS(.v27), .iOS(.v27)],
  products: [
    .library(name: "TemioCore", targets: ["TemioCore"]),
    .library(name: "TemioExport", targets: ["TemioExport"]),
    .executable(name: "TemioDesktop", targets: ["TemioApp"]),
  ],
  targets: [
    .target(name: "TemioCore"),
    .target(name: "TemioExport", dependencies: ["TemioCore"]),
    .executableTarget(name: "TemioApp", dependencies: ["TemioCore", "TemioExport"]),
    .testTarget(name: "TemioCoreTests", dependencies: ["TemioCore", "TemioExport"]),
  ]
)
