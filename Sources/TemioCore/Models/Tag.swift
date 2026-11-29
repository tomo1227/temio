import Foundation
import SwiftData

/// 撮影予定のタグ。Location とは別に Schedule にも付けられる。
@Model
public final class Tag {
  #Unique<Tag>([\.name])

  public var name: String

  /// 多数対多数。inverse は Location.tags 側で宣言済みのため、ここでは素配列。
  public var locations: [Location] = []

  public var schedules: [Schedule] = []

  public init(name: String) {
    self.name = name
  }
}
