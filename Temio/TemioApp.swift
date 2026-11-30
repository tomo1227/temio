import SwiftData
import SwiftUI
import TemioCore

@main
struct TemioApp: App {
  private var container: ModelContainer

  init() {
    container = try! ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      Source.self, Photo.self, WeatherForecast.self, TidePrediction.self, TideEvent.self
    )
  }

  /// Share Extension が App Group に積んだエントリを Inbox の Source に取り込む。
  static func ingestSharedEntries(context: ModelContext) {
    for entry in SharedIngestStore.drain() {
      guard case .url(let url, let title) = ShareIntake.parse([entry.rawText]) else {
        // URL を含まないテキストは本文ごと Source として保持する。
        let source = Source(url: URL(fileURLWithPath: "/"), title: entry.rawText)
        context.insert(source)
        continue
      }
      let source = Source(url: url, title: title)
      context.insert(source)
    }
    try? context.save()
  }

  var body: some Scene {
    WindowGroup {
      RootTabView()
        .environment(\.astronomyService, LocalAstronomyService())
        .environment(
          \.weatherService,
          WeatherKitWeatherService(modelContainer: container)
        )
        .environment(\.tideService, MsilTideService(apiKey: ""))
        .task {
          Self.ingestSharedEntries(context: container.mainContext)
        }
    }
    .modelContainer(container)
  }
}
