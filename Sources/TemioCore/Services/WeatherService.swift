import Foundation

public protocol WeatherService {
  func fetchForecast(latitude: Double, longitude: Double) async throws -> WeatherSummary
}

public struct WeatherSummary {
  public var temperatureCelsius: Double
  public var summary: String
  public var precipitationChance: Double

  public init(temperatureCelsius: Double, summary: String, precipitationChance: Double) {
    self.temperatureCelsius = temperatureCelsius
    self.summary = summary
    self.precipitationChance = precipitationChance
  }
}
