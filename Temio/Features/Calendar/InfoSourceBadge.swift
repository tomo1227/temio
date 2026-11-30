import SwiftUI
import TemioCore

/// 自然情報の取得元を区別するためのバッジ。
struct InfoSourceBadge: View {
  enum Kind: String {
    case computed = "計算値"
    case forecast = "予報"
    case prediction = "予測"
    case observed = "観測"
  }

  let kind: Kind

  var body: some View {
    Text(kind.rawValue)
      .font(TemioTypography.caption2)
      .padding(.horizontal, TemioTheme.Spacing.tight / 2)
      .padding(.vertical, 1)
      .background(Capsule().fill(badgeTint.opacity(0.15)))
      .foregroundStyle(badgeTint)
      .accessibilityLabel("情報源: \(kind.rawValue)")
  }

  private var badgeTint: Color {
    switch kind {
    case .computed: .teal
    case .forecast: .blue
    case .prediction: .indigo
    case .observed: .green
    }
  }
}
