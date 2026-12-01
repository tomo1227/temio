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
  private var timeOfDayRawValue: String?

  public var timeOfDay: SpotTimeOfDay? {
    get { timeOfDayRawValue.flatMap(SpotTimeOfDay.init(rawValue:)) }
    set { timeOfDayRawValue = newValue?.rawValue }
  }

  /// 共有元（SNS / Web から直接登録された場合のみ存在する）。
  @Relationship
  public var source: Source?

  @Relationship(deleteRule: .cascade, inverse: \Visit.location)
  public var visits: [Visit] = []

  @Relationship(deleteRule: .cascade, inverse: \Schedule.location)
  public var schedules: [Schedule] = []

  @Relationship(inverse: \Tag.locations)
  public var tags: [Tag] = []

  @Relationship(deleteRule: .cascade, inverse: \Photo.location)
  public var photos: [Photo] = []

  public init(
    name: String,
    latitude: Double,
    longitude: Double,
    address: String? = nil,
    category: LocationCategory = .other,
    memo: String? = nil,
    bestSeasonStart: Date? = nil,
    bestSeasonEnd: Date? = nil,
    timeOfDay: SpotTimeOfDay? = nil,
    source: Source? = nil
  ) {
    self.name = name
    self.latitude = latitude
    self.longitude = longitude
    self.address = address
    self.category = category
    self.memo = memo
    self.bestSeasonStart = bestSeasonStart
    self.bestSeasonEnd = bestSeasonEnd
    self.timeOfDayRawValue = timeOfDay?.rawValue
    self.source = source
  }
}
