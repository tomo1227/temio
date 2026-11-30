import Foundation
import SwiftData
import TemioCore
import Testing

@Suite struct WeatherServiceTests {
  /// 10 モデル登録済みのインメモリコンテナ。
  static func makeContainer() throws -> ModelContainer {
    let schema = Schema([
      Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      Source.self, Photo.self, WeatherForecast.self, TidePrediction.self, TideEvent.self,
    ])
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(for: schema, configurations: [configuration])
  }

  static func makeContext() throws -> ModelContext {
    let context = ModelContext(try Self.makeContainer())
    context.autosaveEnabled = false
    return context
  }

  static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
    Calendar.current.date(
      from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
    )!
  }

  static func hour(_ time: Date, summary: String, temperature: Double) -> HourWeather {
    HourWeather(
      time: time, weatherSummary: summary, temperatureCelsius: temperature, cloudCover: 0.5,
      windSpeed: 3.0, precipitationChance: 0.1
    )
  }

  // MARK: - mapHour

  @Test func mapHourConvertsPrimitivesToHourWeather() {
    let time = Self.date(2026, 4, 5, hour: 13)
    let mapped = WeatherKitWeatherService.mapHour(
      date: time, conditionName: "clear", symbolName: "sun.max",
      temperatureCelsius: 18.5, cloudCover: 0.1, windSpeed: 2.5, precipitationChance: 0.0
    )
    #expect(mapped.time == time)
    #expect(mapped.weatherSummary == "晴れ")
    #expect(mapped.temperatureCelsius == 18.5)
    #expect(mapped.cloudCover == 0.1)
    #expect(mapped.windSpeed == 2.5)
    #expect(mapped.precipitationChance == 0.0)
  }

  @Test func mapHourKeepsUnknownConditionName() {
    let mapped = WeatherKitWeatherService.mapHour(
      date: Self.date(2026, 4, 5, hour: 13), conditionName: "futureCondition",
      symbolName: "questionmark",
      temperatureCelsius: 10.0, cloudCover: 0.0, windSpeed: 0.0, precipitationChance: 0.0
    )
    #expect(mapped.weatherSummary == "futureCondition")
  }

  // MARK: - japaneseLabel

  @Test func japaneseLabelCoversRepresentativeConditions() {
    #expect(WeatherKitWeatherService.japaneseLabel(for: "clear") == "晴れ")
    #expect(WeatherKitWeatherService.japaneseLabel(for: "partlyCloudy") == "所により曇り")
    #expect(WeatherKitWeatherService.japaneseLabel(for: "rain") == "雨")
    #expect(WeatherKitWeatherService.japaneseLabel(for: "snow") == "雪")
    #expect(WeatherKitWeatherService.japaneseLabel(for: "thunderstorms") == "雷雨")
  }

  @Test func japaneseLabelFallsBackToRawName() {
    #expect(WeatherKitWeatherService.japaneseLabel(for: "notACondition") == "notACondition")
  }

  // MARK: - WeatherForecastCache

  @Test func locationKeyRoundsToOneDecimal() {
    #expect(
      WeatherForecastCache.locationKey(latitude: 35.6812, longitude: 139.7671) == "35.7,139.8")
    #expect(
      WeatherForecastCache.locationKey(latitude: 35.6499, longitude: 138.5711) == "35.6,138.6")
  }

  @Test func isFreshAcceptsForecastInsideTtlContainingDay() throws {
    let context = try Self.makeContext()
    let dayStart = Self.date(2026, 4, 5)
    let hourly = [
      Self.hour(dayStart.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0),
      Self.hour(dayStart.addingTimeInterval(7200), summary: "曇り", temperature: 16.0),
    ]
    let forecast = try WeatherForecastCache.store(hourly, locationKey: "35.7,139.8", in: context)
    #expect(
      WeatherForecastCache.isFresh(
        forecast, dayStart: dayStart, now: forecast.fetchedAt.addingTimeInterval(10 * 60)
      )
    )
  }

  @Test func isFreshRejectsForecastOlderThanTtl() throws {
    let context = try Self.makeContext()
    let dayStart = Self.date(2026, 4, 5)
    let hourly = [Self.hour(dayStart.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0)]
    let forecast = try WeatherForecastCache.store(hourly, locationKey: "35.7,139.8", in: context)
    #expect(
      !WeatherForecastCache.isFresh(
        forecast, dayStart: dayStart, now: forecast.fetchedAt.addingTimeInterval(31 * 60)
      )
    )
  }

  @Test func isFreshRejectsForecastWithoutRequestedDay() throws {
    let context = try Self.makeContext()
    let dayStart = Self.date(2026, 4, 5)
    let otherDay = Self.date(2026, 4, 10)
    let hourly = [Self.hour(otherDay.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0)]
    let forecast = try WeatherForecastCache.store(hourly, locationKey: "35.7,139.8", in: context)
    #expect(
      !WeatherForecastCache.isFresh(
        forecast, dayStart: dayStart, now: forecast.fetchedAt.addingTimeInterval(10 * 60)
      )
    )
  }

  @Test func isFreshRejectsFutureFetchedAt() throws {
    let context = try Self.makeContext()
    let dayStart = Self.date(2026, 4, 5)
    let hourly = [Self.hour(dayStart.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0)]
    let forecast = try WeatherForecastCache.store(hourly, locationKey: "35.7,139.8", in: context)
    #expect(
      !WeatherForecastCache.isFresh(
        forecast, dayStart: dayStart, now: forecast.fetchedAt.addingTimeInterval(-60)
      )
    )
  }

  @Test func storeOverwritesExistingLocationKey() throws {
    let context = try Self.makeContext()
    let dayStart = Self.date(2026, 4, 5)
    let first = [Self.hour(dayStart.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0)]
    let storedFirst = try WeatherForecastCache.store(first, locationKey: "35.7,139.8", in: context)
    let second = [Self.hour(dayStart.addingTimeInterval(3600), summary: "曇り", temperature: 17.0)]
    let storedSecond = try WeatherForecastCache.store(
      second, locationKey: "35.7,139.8", in: context)

    #expect(storedSecond.persistentModelID == storedFirst.persistentModelID)
    let all = try context.fetch(FetchDescriptor<WeatherForecast>())
    #expect(all.count == 1)
    #expect(all.first?.hourly.first?.weatherSummary == "曇り")
  }

  @Test func forecastReturnsNilForUnknownKey() throws {
    let context = try Self.makeContext()
    let found = try WeatherForecastCache.forecast(locationKey: "35.7,139.8", in: context)
    #expect(found == nil)
  }

  // MARK: - MockWeatherService

  @Test func mockServiceReturnsConfiguredForecast() async throws {
    let dayStart = Self.date(2026, 4, 5)
    let hourly = [Self.hour(dayStart.addingTimeInterval(3600), summary: "晴れ", temperature: 15.0)]
    let service = MockWeatherService(hourly: hourly)
    let result = try await service.fetchHourlyForecast(
      latitude: 35.7, longitude: 139.8, dayStart: dayStart, calendar: .current
    )
    #expect(result == hourly)
    #expect(service.callCount == 1)
    #expect(service.receivedLatitude == 35.7)
    #expect(service.receivedLongitude == 139.8)
    #expect(service.receivedDayStart == dayStart)
  }
}

/// テスト・プレビュー用の天気サービスモック。
public final class MockWeatherService: WeatherService, @unchecked Sendable {
  public let hourly: [HourWeather]
  public private(set) var callCount = 0
  public private(set) var receivedLatitude: Double?
  public private(set) var receivedLongitude: Double?
  public private(set) var receivedDayStart: Date?

  public init(hourly: [HourWeather] = []) {
    self.hourly = hourly
  }

  public func fetchHourlyForecast(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [HourWeather] {
    callCount += 1
    receivedLatitude = latitude
    receivedLongitude = longitude
    receivedDayStart = dayStart
    return hourly
  }
}
