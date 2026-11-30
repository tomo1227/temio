import SwiftUI

/// 自然情報の共通行。
struct NaturalInfoRow: View {
  let label: String
  let value: String
  var accessibilityValue: String?

  var body: some View {
    HStack(alignment: .firstTextBaseline) {
      Text(label)
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
      Spacer(minLength: TemioTheme.Spacing.tight / 2)
      Text(value)
        .font(TemioTypography.caption.weight(.medium))
        .multilineTextAlignment(.trailing)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(label)
    .accessibilityValue(accessibilityValue ?? value)
  }
}
