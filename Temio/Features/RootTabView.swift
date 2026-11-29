import SwiftUI

/// アプリのルートタブ。要件 §4 のメインナビゲーション順。
struct RootTabView: View {
  var body: some View {
    TabView {
      Tab("地図", systemImage: "map") {
        MapView()
      }
      Tab("Discover", systemImage: "sparkles.rectangle.stack") {
        DiscoverView()
      }
      Tab("カレンダー", systemImage: "calendar") {
        CalendarView()
      }
      Tab("ジャーナル", systemImage: "book") {
        JournalView()
      }
    }
  }
}
