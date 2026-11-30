import SwiftUI
import TemioCore

/// 1 日の詳細パネルに表示する自然情報セクション。太陽・月・潮汐・天気予報。
struct NaturalInfoSection: View {
  let info: NaturalInfo

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
      locationHeader

      SunInfoView(info: info)
      MoonInfoView(info: info)
      TideInfoView(info: info)
      WeatherForecastView(info: info)
    }
  }

  private var locationHeader: some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      Image(systemName: "mappin.and.ellipse")
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
      Text(locationLabel)
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("計算対象地点: \(locationLabel)")
  }

  private var locationLabel: String {
    if let name = info.locationName {
      return name
    }
    return "既定地点"
  }
}
