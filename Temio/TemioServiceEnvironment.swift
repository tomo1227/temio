import SwiftUI
import TemioCore

/// 自然情報で使うサービスを SwiftUI 環境に注入するためのキー。
private struct TemioAstronomyServiceKey: EnvironmentKey {
  static let defaultValue: any AstronomyService = LocalAstronomyService()
}

private struct TemioWeatherServiceKey: EnvironmentKey {
  static let defaultValue: any WeatherService = WeatherKitWeatherService()
}

private struct TemioTideServiceKey: EnvironmentKey {
  static let defaultValue: any TideService = MsilTideService(apiKey: "")
}

extension EnvironmentValues {
  /// 天体計算サービス。
  var astronomyService: any AstronomyService {
    get { self[TemioAstronomyServiceKey.self] }
    set { self[TemioAstronomyServiceKey.self] = newValue }
  }

  /// 天気予報サービス。
  var weatherService: any WeatherService {
    get { self[TemioWeatherServiceKey.self] }
    set { self[TemioWeatherServiceKey.self] = newValue }
  }

  /// 潮汐予測サービス。
  var tideService: any TideService {
    get { self[TemioTideServiceKey.self] }
    set { self[TemioTideServiceKey.self] = newValue }
  }
}
