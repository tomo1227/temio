import Foundation

/// 天気予報のサービス境界。UI とドメイン層から WeatherKit に直接依存させない。
public protocol WeatherService: Sendable {
  /// 指定日の 1 時間ごとの天気予報を返す。
  /// 実装は TTL キャッシュ（WeatherForecast）を担い、WeatherKit の呼び出し枠（R2）を守る。
  func fetchHourlyForecast(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [HourWeather]
}
