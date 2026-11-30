import Foundation
import SwiftUI
import TemioCore

/// 指定した日の自然情報を天体計算・天気予報から取得する。
@Observable
@MainActor
final class NaturalInfoModel {
  private let astronomyService: any AstronomyService
  private let weatherService: any WeatherService
  private let calendar: Calendar
  private var cache: [String: NaturalInfo] = [:]

  /// 予約語との重複を避け、常に再計算できるプロパティにする。
  var info: NaturalInfo

  init(
    initialInfo: NaturalInfo,
    astronomyService: any AstronomyService,
    weatherService: any WeatherService,
    calendar: Calendar = .current
  ) {
    self.info = initialInfo
    self.astronomyService = astronomyService
    self.weatherService = weatherService
    self.calendar = calendar
  }

  /// 既定地点（東京）。
  static let defaultLocation = GeoPoint(latitude: 35.6812, longitude: 139.7671)

  func load(
    day: Date,
    latitude: Double,
    longitude: Double,
    locationName: String?,
    isDefaultLocation: Bool
  ) async {
    let dayStart = calendar.startOfDay(for: day)
    let cacheKey = cacheKey(
      dayStart: dayStart,
      latitude: latitude,
      longitude: longitude
    )
    if let cached = cache[cacheKey] {
      info = cached
      return
    }

    var info = NaturalInfo.empty(
      locationName: locationName,
      isDefaultLocation: isDefaultLocation
    )
    let cheapLunar = LunarCalculator(location: Self.defaultLocation)
    let unixSeconds = dayStart.timeIntervalSince1970
    info.moonAge = cheapLunar.moonAge(unixSeconds)
    info.moonIllumination = cheapLunar.illuminatedFraction(unixSeconds)
    info.moonPhase = cheapLunar.phase(at: unixSeconds)

    async let sun: SunEvents? = loadSunEvents(
      latitude: latitude, longitude: longitude, dayStart: dayStart
    )
    async let moon: MoonEvents? = loadMoonEvents(
      latitude: latitude, longitude: longitude, dayStart: dayStart
    )
    async let weather: WeatherResult = loadWeather(
      latitude: latitude, longitude: longitude, dayStart: dayStart
    )

    if let sun = await sun {
      info.sunrise = sun.sunrise
      info.sunset = sun.sunset
      let windows = LightWindows(location: GeoPoint(latitude: latitude, longitude: longitude))
      info.morningGoldenHour = windows.morningGoldenHour(from: dayStart, calendar: calendar)
      info.eveningGoldenHour = windows.eveningGoldenHour(from: dayStart, calendar: calendar)
      info.morningBlueHour = windows.morningBlueHour(from: dayStart, calendar: calendar)
      info.eveningBlueHour = windows.eveningBlueHour(from: dayStart, calendar: calendar)
    }
    if let moon = await moon {
      info.moonrise = moon.moonrise
      info.moonset = moon.moonset
      info.moonAge = moon.age
      info.moonIllumination = moon.illuminatedFraction
      info.moonPhase = moon.phase
    }
    switch await weather {
    case .success(let hourly):
      info.hourlyWeather = hourly
    case .failure(let error):
      info.weatherError = error
    }

    cache[cacheKey] = info
    self.info = info
  }

  private func loadSunEvents(
    latitude: Double, longitude: Double, dayStart: Date
  ) async -> SunEvents? {
    do {
      return try await astronomyService.sunEvents(
        latitude: latitude, longitude: longitude, dayStart: dayStart, calendar: calendar
      )
    } catch {
      return nil
    }
  }

  private func loadMoonEvents(
    latitude: Double, longitude: Double, dayStart: Date
  ) async -> MoonEvents? {
    do {
      return try await astronomyService.moonEvents(
        latitude: latitude, longitude: longitude, dayStart: dayStart, calendar: calendar
      )
    } catch {
      return nil
    }
  }

  private func loadWeather(
    latitude: Double, longitude: Double, dayStart: Date
  ) async -> WeatherResult {
    do {
      let hourly = try await weatherService.fetchHourlyForecast(
        latitude: latitude, longitude: longitude, dayStart: dayStart, calendar: calendar
      )
      return .success(hourly)
    } catch let error as WeatherKitWeatherServiceError {
      switch error {
      case .permissionDenied:
        return .failure(.permissionDenied)
      case .unknown:
        return .failure(.unavailable)
      }
    } catch {
      return .failure(.unavailable)
    }
  }

  private enum WeatherResult {
    case success([HourWeather])
    case failure(NaturalInfo.WeatherErrorKind)
  }

  private func cacheKey(dayStart: Date, latitude: Double, longitude: Double) -> String {
    let locationPart = String(format: "%.3f_%.3f", latitude, longitude)
    return "\(dayStart.timeIntervalSince1970)_\(locationPart)"
  }
}
