import Foundation
import TemioCore

/// カレンダー 1 日分の自然情報。計算値・予報は取得元を区別して扱う。
struct NaturalInfo: Equatable {
  /// 情報の算出に使った地点。
  var locationName: String?

  var sunrise: Date?
  var sunset: Date?
  var morningGoldenHour: DateInterval?
  var eveningGoldenHour: DateInterval?
  var morningBlueHour: DateInterval?
  var eveningBlueHour: DateInterval?

  var moonrise: Date?
  var moonset: Date?
  var moonAge: Double?
  var moonIllumination: Double?
  var moonPhase: MoonPhase?

  var hourlyWeather: [HourWeather]
  var weatherError: WeatherErrorKind?

  /// 地点名。既定地点で計算した場合は nil。
  var isDefaultLocation: Bool

  enum WeatherErrorKind: Equatable {
    case permissionDenied
    case unavailable
  }

  static func empty(locationName: String?, isDefaultLocation: Bool) -> NaturalInfo {
    NaturalInfo(
      locationName: locationName,
      sunrise: nil,
      sunset: nil,
      morningGoldenHour: nil,
      eveningGoldenHour: nil,
      morningBlueHour: nil,
      eveningBlueHour: nil,
      moonrise: nil,
      moonset: nil,
      moonAge: nil,
      moonIllumination: nil,
      moonPhase: nil,
      hourlyWeather: [],
      weatherError: nil,
      isDefaultLocation: isDefaultLocation
    )
  }
}
