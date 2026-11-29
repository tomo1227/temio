import SwiftUI
import TemioCore

/// スポットの基本情報を一枚のカードにまとめたコンポーネント。
///
/// 一覧・Discover・検索結果で共通して使う。liquid-glass の上では背景が透ける。
struct LocationCard: View {
  let location: Location

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
      HStack(spacing: TemioTheme.Spacing.tight) {
        Image(systemName: location.category.style.symbol)
          .foregroundStyle(location.category.style.tint)
        Text(location.name)
          .font(TemioTypography.heading)
          .lineLimit(1)
      }
      if let address = location.address, !address.isEmpty {
        Text(address)
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      if !location.tags.isEmpty {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: TemioTheme.Spacing.tight / 2) {
            ForEach(location.tags) { tag in
              Text(tag.name)
                .font(TemioTypography.caption)
                .padding(.horizontal, TemioTheme.Spacing.tight)
                .padding(.vertical, 4)
                .background(Capsule().fill(.quaternary))
            }
          }
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(TemioTheme.Spacing.edge)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.card))
  }
}
