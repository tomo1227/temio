import SwiftUI

/// 自然情報セクションの見出し。情報の種類と取得元を明示する。
struct NaturalInfoSectionHeader: View {
  let title: String
  let systemImage: String
  let badge: InfoSourceBadge.Kind

  var body: some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      Image(systemName: systemImage)
        .font(TemioTypography.caption.weight(.semibold))
        .foregroundStyle(.tint)
      Text(title)
        .font(TemioTypography.heading)
      InfoSourceBadge(kind: badge)
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}
