import SwiftData
import SwiftUI
import TemioCore

@main
struct TemioApp: App {
  private var container: ModelContainer

  init() {
    container = try! ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self
    )
  }

  var body: some Scene {
    WindowGroup {
      Text("Temio")
    }
    .modelContainer(container)
  }
}
