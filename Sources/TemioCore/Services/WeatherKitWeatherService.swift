import CoreLocation
import Foundation
import SwiftData
import WeatherKit

/// WeatherKit を叩く WeatherService 実装。
/// 取得結果は WeatherForecast（TTL キャッシュ）に保存し、呼び出し枠 R2 を守る。
public struct WeatherKitWeatherService: WeatherService {
  private let modelContainer: ModelContainer?

  /// modelContainer を渡すと TTL キャッシュを利用する。nil なら常に WeatherKit を呼ぶ。
  public init(modelContainer: ModelContainer? = nil) {
    self.modelContainer = modelContainer
  }

  public func fetchHourlyForecast(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [HourWeather] {
    let locationKey = WeatherForecastCache.locationKey(latitude: latitude, longitude: longitude)
    if let container = modelContainer,
      let cached = try cachedForecast(
        locationKey: locationKey, dayStart: dayStart, container: container
      )
    {
      return cached
    }
    let hourly = try await requestHourlyForecast(
      latitude: latitude, longitude: longitude, dayStart: dayStart, calendar: calendar
    )
    if let container = modelContainer, !hourly.isEmpty {
      try storeForecast(hourly, locationKey: locationKey, container: container)
    }
    return hourly
  }

  /// TTL キャッシュから指定日の予報を取り出す（actor 分離のため同期で行う）。
  private func cachedForecast(
    locationKey: String, dayStart: Date, container: ModelContainer
  ) throws -> [HourWeather]? {
    let context = ModelContext(container)
    context.autosaveEnabled = false
    guard let forecast = try WeatherForecastCache.forecast(locationKey: locationKey, in: context),
      WeatherForecastCache.isFresh(forecast, dayStart: dayStart, now: Date())
    else { return nil }
    return forecast.hourly.filter {
      $0.time >= dayStart && $0.time < WeatherForecastCache.dayEnd(of: dayStart)
    }
  }

  /// 取得した予報を TTL キャッシュに保存する（actor 分離のため同期で行う）。
  private func storeForecast(
    _ hourly: [HourWeather], locationKey: String, container: ModelContainer
  ) throws {
    let context = ModelContext(container)
    context.autosaveEnabled = false
    try WeatherForecastCache.store(hourly, locationKey: locationKey, in: context)
  }

  /// WeatherKit から指定日の 1 時間ごとの予報を取得する。
  private func requestHourlyForecast(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [HourWeather] {
    let dayEnd = WeatherForecastCache.dayEnd(of: dayStart, calendar: calendar)
    let location = CLLocation(latitude: latitude, longitude: longitude)
    do {
      let weather = try await WeatherKit.WeatherService.shared.weather(
        for: location, including: .hourly(startDate: dayStart, endDate: dayEnd)
      )
      return weather.compactMap { element in
        WeatherKitWeatherService.mapHour(
          date: element.date,
          conditionName: String(describing: element.condition),
          symbolName: element.symbolName,
          temperatureCelsius: element.temperature.converted(to: .celsius).value,
          cloudCover: element.cloudCover,
          windSpeed: element.wind.speed.converted(to: .metersPerSecond).value,
          precipitationChance: element.precipitationChance
        )
      }
    } catch let error as WeatherKit.WeatherError {
      throw WeatherKitWeatherService.mapError(error)
    }
  }

  /// WeatherError を TemioCore のエラーに写像する。
  static func mapError(_ error: WeatherKit.WeatherError) -> WeatherKitWeatherServiceError {
    switch error {
    case .permissionDenied: return .permissionDenied
    case .unknown: return .unknown
    @unknown default: return .unknown
    }
  }

  /// WeatherKit.HourWeather は Decodable のみでメンバーイニシャライザが無いため、
  /// プリミティブだけの純関数で写像する。テストはこの関数で WeatherKit なしに検証できる。
  public static func mapHour(
    date: Date, conditionName: String, symbolName: String, temperatureCelsius: Double,
    cloudCover: Double, windSpeed: Double, precipitationChance: Double
  ) -> HourWeather {
    HourWeather(
      time: date,
      weatherSummary: japaneseLabel(for: conditionName),
      temperatureCelsius: temperatureCelsius,
      cloudCover: cloudCover,
      windSpeed: windSpeed,
      precipitationChance: precipitationChance
    )
  }

  /// WeatherKit の天気状態を日本語ラベルに変換する（34 ケース網羅）。
  public static func japaneseLabel(for conditionName: String) -> String {
    guard let condition = WeatherCondition(name: conditionName) else {
      return conditionName
    }
    return condition.japaneseName
  }
}

/// WeatherKitWeatherService が投げるエラー。
public enum WeatherKitWeatherServiceError: Error, Equatable, Sendable {
  /// ユーザーが位置情報サービスで天気情報の利用を許可していない。
  case permissionDenied
  /// その他の WeatherKit エラー。
  case unknown
}

/// WeatherCondition の日本語ラベル。description は英語のため、TemioCore 側で変換する。
extension WeatherCondition {
  /// rawValue 文字列から WeatherCondition を復元する。
  init?(name: String) {
    self.init(rawValue: name)
  }

  /// 天気状態の日本語ラベル。
  var japaneseName: String {
    switch self {
    case .blizzard: return "ブリザード"
    case .blowingDust: return "砂ぼうり"
    case .blowingSnow: return "地吹雪"
    case .breezy: return "さわやかな風"
    case .clear: return "晴れ"
    case .cloudy: return "曇り"
    case .drizzle: return "霧雨"
    case .flurries: return "風雪"
    case .foggy: return "霧"
    case .freezingDrizzle: return "着氷性の霧雨"
    case .freezingRain: return "着氷性の雨"
    case .frigid: return "厳寒"
    case .hail: return "ひょう"
    case .haze: return "もや"
    case .heavyRain: return "大雨"
    case .heavySnow: return "大雪"
    case .hot: return "暑い"
    case .hurricane: return "ハリケーン"
    case .isolatedThunderstorms: return "局地的な雷雨"
    case .mostlyClear: return "おおむね晴れ"
    case .mostlyCloudy: return "おおむね曇り"
    case .partlyCloudy: return "所により曇り"
    case .rain: return "雨"
    case .scatteredThunderstorms: return "ところにより雷雨"
    case .sleet: return "みぞれ"
    case .smoky: return "煙霧"
    case .snow: return "雪"
    case .strongStorms: return "激しい雷雨"
    case .sunFlurries: return "日差しの雪"
    case .sunShowers: return "天気雨"
    case .thunderstorms: return "雷雨"
    case .tropicalStorm: return "熱帯低気圧"
    case .windy: return "強風"
    case .wintryMix: return "冬の混在"
    @unknown default: return String(describing: self)
    }
  }
}
