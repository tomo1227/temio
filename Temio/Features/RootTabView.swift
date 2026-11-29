import SwiftUI

/// アプリのルートタブ。要件 §4 のメインナビゲーション順。
struct RootTabView: View {
  var body: some View {
    TabView {
      Tab("地図", systemImage: "map") {
        FeaturePlaceholderView(
          title: "地図",
          systemImage: "map",
          message: "Phase 2 で実装予定です。")
      }
      Tab("Discover", systemImage: "sparkles.rectangle.stack") {
        DiscoverView()
      }
      Tab("カレンダー", systemImage: "calendar") {
        FeaturePlaceholderView(
          title: "カレンダー",
          systemImage: "calendar",
          message: "Phase 3 で実装予定です。")
      }
      Tab("ジャーナル", systemImage: "book") {
        FeaturePlaceholderView(
          title: "ジャーナル",
          systemImage: "book",
          message: "Phase 3 で実装予定です。")
      }
    }
  }
}
