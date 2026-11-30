import SwiftUI

/// アプリのルートタブ。要件 §4 のメインナビゲーション順。
struct RootTabView: View {
  @State private var selection: RootTab?

  init() {
    // デバッグ支援: 起動引数 --probe-tab=calendar でカレンダータブを直接開く。
    if let arg = ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix("--probe-tab=") }) {
      _selection = State(initialValue: RootTab(rawValue: String(arg.dropFirst("--probe-tab=".count))))
    }
  }

  var body: some View {
    TabView(selection: $selection) {
      Tab("地図", systemImage: "map", value: .map) {
        MapView()
      }
      Tab("Discover", systemImage: "sparkles.rectangle.stack", value: .discover) {
        DiscoverView()
      }
      Tab("カレンダー", systemImage: "calendar", value: .calendar) {
        CalendarView()
      }
      Tab("ジャーナル", systemImage: "book", value: .journal) {
        JournalView()
      }
    }
  }
}

enum RootTab: String, Hashable {
  case map, discover, calendar, journal
}
