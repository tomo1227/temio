import Foundation
import SwiftData

/// 撮影スポット。Visit（訪問記録）や Schedule（撮影予定）から独立したエンティティ。
@Model
public final class Location {
  #Unique<Location>([\.name, \.latitude, \.longitude])

  public var name: String
  public var latitude: Double
  public var longitude: Double
  public var address: String?
  public var category: LocationCategory
  public var memo: String?
  public var bestSeasonStart: Date?
  public var bestSeasonEnd: Date?
  public var sourceURL: URL?

  @Relationship(deleteRule: .cascade, inverse: \Visit.location)
  public var visits: [Visit] = []

  @Relationship(deleteRule: .cascade, inverse: \Schedule.location)
  public var schedules: [Schedule] = []

  @Relationship(inverse: \Tag.locations)
  public var tags: [Tag] = []

  public init(
    name: String,
    latitude: Double,
    longitude: Double,
    address: String? = nil,
    category: LocationCategory = .other,
    memo: String? = nil,
    bestSeasonStart: Date? = nil,
    bestSeasonEnd: Date? = nil,
    sourceURL: URL? = nil
  ) {
    self.name = name
    self.latitude = latitude
    self.longitude = longitude
    self.address = address
    self.category = category
    self.memo = memo
    self.bestSeasonStart = bestSeasonStart
    self.bestSeasonEnd = bestSeasonEnd
    self.sourceURL = sourceURL
  }
}

/// 撮影スポットの分類。
public enum LocationCategory: String, Codable, CaseIterable, Identifiable {
  case natureLandscape
  case astrophotography
  case flowersPlants
  case seaWater
  case architectureCityscape
  case wildlife
  case other

  public var id: String { rawValue }
}

/// 訪問記録。同じ Location に複数年分を紐付けられる。
@Model
public final class Visit {
  public var location: Location
  public var visitedAt: Date
  public var memo: String?
  public var rating: Int?

  @Relationship(deleteRule: .cascade, inverse: \EnvironmentalCondition.visit)
  public var environment: EnvironmentalCondition?

  init(location: Location, visitedAt: Date, memo: String? = nil, rating: Int? = nil) {
    self.location = location
    self.visitedAt = visitedAt
    self.memo = memo
    self.rating = rating
  }
}

/// 未来の撮影予定。
@Model
public final class Schedule {
  public var location: Location
  public var startsAt: Date
  public var endsAt: Date
  public var status: ScheduleStatus
  public var memo: String?

  public init(
    location: Location,
    startsAt: Date,
    endsAt: Date,
    status: ScheduleStatus = .planned,
    memo: String? = nil
  ) {
    self.location = location
    self.startsAt = startsAt
    self.endsAt = endsAt
    self.status = status
    self.memo = memo
  }
}

public enum ScheduleStatus: String, Codable, CaseIterable, Identifiable {
  case planned
  case confirmed
  case completed
  case canceled

  public var id: String { rawValue }
}

/// 訪問時に観測した自然環境の記録。
@Model
public final class EnvironmentalCondition {
  var visit: Visit?
  public var temperatureCelsius: Double?
  public var weatherSummary: String?
  public var moonPhaseName: String?
  public var tideLevelMeters: Double?

  public init(
    temperatureCelsius: Double? = nil,
    weatherSummary: String? = nil,
    moonPhaseName: String? = nil,
    tideLevelMeters: Double? = nil
  ) {
    self.temperatureCelsius = temperatureCelsius
    self.weatherSummary = weatherSummary
    self.moonPhaseName = moonPhaseName
    self.tideLevelMeters = tideLevelMeters
  }
}

/// タグ。1つの Location に複数設定できる。
@Model
public final class Tag {
  #Unique<Tag>([\.name])

  public var name: String
  public var locations: [Location] = []

  public init(name: String) {
    self.name = name
  }
}
