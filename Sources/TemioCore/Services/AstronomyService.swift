import Foundation

/// 天文計算のサービス境界。UI とドメイン層から直接計算ライブラリに依存させない。
public protocol AstronomyService: Sendable {
  /// 指定日の太陽イベント（日出没・薄明・南中）を返す。
  func sunEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> SunEvents

  /// 指定日の月イベント（月出没・月齢・月相・照度）を返す。
  func moonEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> MoonEvents
}

/// ローカル計算による AstronomyService の標準実装。
public struct LocalAstronomyService: AstronomyService {
  public init() {}

  public func sunEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> SunEvents {
    let calculator = SolarCalculator(location: GeoPoint(latitude: latitude, longitude: longitude))
    return calculator.events(from: dayStart, calendar: calendar)
  }

  public func moonEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> MoonEvents {
    let calculator = LunarCalculator(location: GeoPoint(latitude: latitude, longitude: longitude))
    return calculator.events(from: dayStart, calendar: calendar)
  }
}
