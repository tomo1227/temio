import SwiftUI

/// タグ名をカプセル状のチップで表示する。スポットカード・詳細画面で共通。
struct TagChip: View {
  let name: String

  var body: some View {
    Text(name)
      .font(TemioTypography.caption)
      .padding(.horizontal, TemioTheme.Spacing.tight)
      .padding(.vertical, 4)
      .background(Capsule().fill(.quaternary))
  }
}
