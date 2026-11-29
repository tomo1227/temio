import Foundation
import SwiftData

/// 訪問時に観測した自然環境の記録。天気予報（WeatherForecast）とは区別する。
@Model
public final class EnvironmentalCondition {
  public var visit: Visit?
  public var weatherSummary: String?
  public var temperatureCelsius: Double?
  public var cloudCover: Double?
  public var windSpeed: Double?
  public var precipitationChance: Double?
  public var moonPhaseName: String?
  /// 月の照度（0...1）。
  public var moonIllumination: Double?
  public var tideLevelMeters: Double?
  /// 実際の開花状況。
  public var bloomingStatus: String?
  /// 実際の紅葉状況。
  public var foliageStatus: String?

  @Relationship(deleteRule: .cascade, inverse: \TideEvent.condition)
  public var tideEvents: [TideEvent] = []

  public init(
    weatherSummary: String? = nil,
    temperatureCelsius: Double? = nil,
    cloudCover: Double? = nil,
    windSpeed: Double? = nil,
    precipitationChance: Double? = nil,
    moonPhaseName: String? = nil,
    moonIllumination: Double? = nil,
    tideLevelMeters: Double? = nil,
    bloomingStatus: String? = nil,
    foliageStatus: String? = nil
  ) {
    self.weatherSummary = weatherSummary
    self.temperatureCelsius = temperatureCelsius
    self.cloudCover = cloudCover
    self.windSpeed = windSpeed
    self.precipitationChance = precipitationChance
    self.moonPhaseName = moonPhaseName
    self.moonIllumination = moonIllumination
    self.tideLevelMeters = tideLevelMeters
    self.bloomingStatus = bloomingStatus
    self.foliageStatus = foliageStatus
  }
}
