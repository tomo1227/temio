import Foundation
import SwiftData

/// 訪問記録。同じ Location に複数年分を紐付けられる。
@Model
public final class Visit {
  public var location: Location
  public var visitedAt: Date
  public var memo: String?
  public var rating: Int?
  public var shootingTime: String?

  @Relationship(deleteRule: .cascade, inverse: \EnvironmentalCondition.visit)
  public var environment: EnvironmentalCondition?

  /// 作例（写真 / リンク）。
  @Relationship(deleteRule: .cascade, inverse: \Photo.visit)
  public var works: [Photo] = []

  public init(
    location: Location,
    visitedAt: Date,
    memo: String? = nil,
    rating: Int? = nil,
    shootingTime: String? = nil,
    environment: EnvironmentalCondition? = nil
  ) {
    self.location = location
    self.visitedAt = visitedAt
    self.memo = memo
    self.rating = rating
    self.shootingTime = shootingTime
    self.environment = environment
  }
}
