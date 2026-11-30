import SwiftUI
import TemioCore

/// 太陽の自然情報。日の出入りと撮影に適した光の時間帯。
struct SunInfoView: View {
  let info: NaturalInfo

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      NaturalInfoSectionHeader(title: "太陽", systemImage: "sun.max.fill", badge: .computed)

      if let sunrise = info.sunrise, let sunset = info.sunset {
        NaturalInfoRow(
          label: "日の出／日の入り",
          value: "\(NaturalInfoFormatting.time(sunrise)) / \(NaturalInfoFormatting.time(sunset))"
        )
      } else {
        NaturalInfoRow(label: "日の出入り", value: "計算できませんでした")
      }

      if let morning = info.morningGoldenHour {
        NaturalInfoRow(
          label: "朝ゴールデンアワー",
          value: NaturalInfoFormatting.interval(morning)
        )
      }
      if let evening = info.eveningGoldenHour {
        NaturalInfoRow(
          label: "夕ゴールデンアワー",
          value: NaturalInfoFormatting.interval(evening)
        )
      }
      if let morning = info.morningBlueHour {
        NaturalInfoRow(
          label: "朝ブルーアワー",
          value: NaturalInfoFormatting.interval(morning)
        )
      }
      if let evening = info.eveningBlueHour {
        NaturalInfoRow(
          label: "夕ブルーアワー",
          value: NaturalInfoFormatting.interval(evening)
        )
      }
    }
  }
}
