import Foundation
import SwiftData

/// 未来の撮影予定。
@Model
public final class Schedule {
  public var location: Location
  public var startsAt: Date
  public var endsAt: Date
  public var status: ScheduleStatus
  public var category: LocationCategory?
  public var memo: String?
  public var reminderDate: Date?

  /// 多数対多数。inverse は Tag.schedules 側で宣言済み。
  @Relationship(inverse: \Tag.schedules)
  public var tags: [Tag] = []

  public init(
    location: Location,
    startsAt: Date,
    endsAt: Date,
    status: ScheduleStatus = .planned,
    category: LocationCategory? = nil,
    tags: [Tag] = [],
    memo: String? = nil,
    reminderDate: Date? = nil
  ) {
    self.location = location
    self.startsAt = startsAt
    self.endsAt = endsAt
    self.status = status
    self.category = category
    self.tags = tags
    self.memo = memo
    self.reminderDate = reminderDate
  }
}
