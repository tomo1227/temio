import SwiftUI
import TemioCore

/// 月の自然情報。月齢・月相・月の出入り・照度。
struct MoonInfoView: View {
  let info: NaturalInfo

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      NaturalInfoSectionHeader(title: "月", systemImage: "moon.stars.fill", badge: .computed)

      if let phase = info.moonPhase {
        HStack(spacing: TemioTheme.Spacing.tight / 2) {
          Image(systemName: phase.symbolName)
            .foregroundStyle(.tint)
          Text(phase.japaneseName)
            .font(TemioTypography.body)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("月相: \(phase.japaneseName)")
      }

      if let age = info.moonAge {
        NaturalInfoRow(label: "月齢", value: NaturalInfoFormatting.moonAge(age))
      }
      if let illumination = info.moonIllumination {
        NaturalInfoRow(
          label: "照度",
          value: NaturalInfoFormatting.percent(illumination)
        )
      }
      if let moonrise = info.moonrise, let moonset = info.moonset {
        NaturalInfoRow(
          label: "月の出／月の入り",
          value:
            "\(NaturalInfoFormatting.time(moonrise)) / \(NaturalInfoFormatting.time(moonset))"
        )
      } else if info.moonrise == nil, info.moonset == nil {
        NaturalInfoRow(label: "月の出／月の入り", value: "この日はありません")
      }
    }
  }
}
