import SwiftUI
import TemioCore

/// 天気予報セクション。WeatherKit の予報を時間ごとに表示する。
struct WeatherForecastView: View {
  let info: NaturalInfo

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      NaturalInfoSectionHeader(title: "天気予報", systemImage: "cloud.sun.fill", badge: .forecast)

      if let error = info.weatherError {
        Text(errorMessage(error))
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      } else if info.hourlyWeather.isEmpty {
        Text("予報データはありません")
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      } else {
        ForEach(info.hourlyWeather, id: \.time) { hour in
          HourWeatherRow(weather: hour)
        }
      }
    }
  }

  private func errorMessage(_ error: NaturalInfo.WeatherErrorKind) -> String {
    switch error {
    case .permissionDenied:
      "天気情報へのアクセスが許可されていません"
    case .unavailable:
      "天気予報を取得できませんでした"
    }
  }
}

/// 1 時間分の天気予報行。
struct HourWeatherRow: View {
  let weather: HourWeather

  var body: some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      Text(NaturalInfoFormatting.time(weather.time))
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
        .monospacedDigit()

      Text(weather.weatherSummary)
        .font(TemioTypography.caption.weight(.medium))

      Spacer(minLength: TemioTheme.Spacing.tight / 2)

      Label(
        NaturalInfoFormatting.temperature(weather.temperatureCelsius),
        systemImage: "thermometer.medium"
      )
      .font(TemioTypography.caption)
      .foregroundStyle(.secondary)

      Label(
        NaturalInfoFormatting.percent(weather.precipitationChance),
        systemImage: "drop.fill"
      )
      .font(TemioTypography.caption)
      .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityText)
  }

  private var accessibilityText: String {
    "\(NaturalInfoFormatting.time(weather.time))、" + "\(weather.weatherSummary)、"
      + "\(NaturalInfoFormatting.temperature(weather.temperatureCelsius))、"
      + "降水確率 \(NaturalInfoFormatting.percent(weather.precipitationChance))"
  }
}
