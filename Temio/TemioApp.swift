import SwiftData
import SwiftUI
import TemioCore

@main
struct TemioApp: App {
  private var container: ModelContainer

  init() {
    container = try! ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      Source.self, Photo.self, WeatherForecast.self, TidePrediction.self
    )
  }

  var body: some Scene {
    WindowGroup {
      RootTabView()
    }
    .modelContainer(container)
  }
}
