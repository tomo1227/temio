import Foundation
import SwiftData

/// WeatherKit の呼び出し結果を WeatherForecast（TTL キャッシュ）に保存するための
/// SwiftData 操作をまとめた実装補助。テストからも利用する。
public struct WeatherForecastCache {
  /// TTL: 予報の鮮度を保ちつつ WeatherKit の無料枠（50 万コール/月）を守る。
  public static let timeToLive: TimeInterval = 30 * 60

  /// 緯度経度からキャッシュキーを作る（小数第 1 位で丸める: 約 1km 粒度）。
  public static func locationKey(latitude: Double, longitude: Double) -> String {
    let lat = (latitude * 10).rounded() / 10
    let lon = (longitude * 10).rounded() / 10
    return String(format: "%.1f,%.1f", lat, lon)
  }

  /// キャッシュが有効（TTL 内で、指定日のデータを含む）かを判定する。
  public static func isFresh(_ forecast: WeatherForecast, dayStart: Date, now: Date) -> Bool {
    let age = now.timeIntervalSince(forecast.fetchedAt)
    guard age >= 0, age < timeToLive else { return false }
    return forecast.hourly.contains { $0.time >= dayStart && $0.time < dayEnd(of: dayStart) }
  }

  /// dayStart の 1 日後（同じ Calendar の 1 日幅）。
  static func dayEnd(of dayStart: Date, calendar: Calendar = .current) -> Date {
    calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86400)
  }

  /// キャッシュキーに一致する予報を取り出す。
  public static func forecast(
    locationKey: String, in context: ModelContext
  ) throws -> WeatherForecast? {
    var descriptor = FetchDescriptor<WeatherForecast>(
      predicate: #Predicate { $0.locationKey == locationKey }
    )
    descriptor.fetchLimit = 1
    return try context.fetch(descriptor).first
  }

  /// 予報をキャッシュに保存する。同キーの既存レコードは上書きする。
  @discardableResult
  public static func store(
    _ hourly: [HourWeather], locationKey: String, in context: ModelContext
  ) throws -> WeatherForecast {
    let fetchedAt = Date()
    if let existing = try forecast(locationKey: locationKey, in: context) {
      existing.fetchedAt = fetchedAt
      existing.hourly = hourly
      try context.save()
      return existing
    }
    let fresh = WeatherForecast(locationKey: locationKey, fetchedAt: fetchedAt, hourly: hourly)
    context.insert(fresh)
    try context.save()
    return fresh
  }
}
