import SwiftUI

/// タブ本体が未実装の機能向けのプレースホルダ画面。
struct FeaturePlaceholderView: View {
  let title: String
  let systemImage: String
  let message: String

  var body: some View {
    ContentUnavailableView {
      Label(title, systemImage: systemImage)
    } description: {
      Text(message)
    }
  }
}
