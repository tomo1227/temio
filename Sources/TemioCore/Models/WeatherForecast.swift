import Foundation
import SwiftData

/// 天気予報の TTL キャッシュ。fetchedAt から期限を判定し、WeatherKit の呼び出し枠を守る。
/// 過去の観測記録（Visit.environment）とは区別する。
@Model
public final class WeatherForecast {
  /// キャッシュのキー（緯度経度の丸めなど）。
  public var locationKey: String
  public var fetchedAt: Date
  public var hourly: [HourWeather]

  public init(locationKey: String, fetchedAt: Date = Date(), hourly: [HourWeather] = []) {
    self.locationKey = locationKey
    self.fetchedAt = fetchedAt
    self.hourly = hourly
  }
}

/// 1時間ごとの天気。
public struct HourWeather: Codable, Hashable, Sendable {
  public var time: Date
  public var weatherSummary: String
  public var temperatureCelsius: Double
  /// 雲量（0...1）。
  public var cloudCover: Double
  /// 風速（m/s）。
  public var windSpeed: Double
  /// 降水確率（0...1）。
  public var precipitationChance: Double

  public init(
    time: Date,
    weatherSummary: String,
    temperatureCelsius: Double,
    cloudCover: Double,
    windSpeed: Double,
    precipitationChance: Double
  ) {
    self.time = time
    self.weatherSummary = weatherSummary
    self.temperatureCelsius = temperatureCelsius
    self.cloudCover = cloudCover
    self.windSpeed = windSpeed
    self.precipitationChance = precipitationChance
  }
}
