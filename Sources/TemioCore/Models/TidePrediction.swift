import Foundation
import SwiftData

/// 潮汐予測の TTL キャッシュ。海しる API のレスポンスを保持する。
@Model
public final class TidePrediction {
  /// 海しるの観測地点コード。
  public var stationCode: String
  public var fetchedAt: Date
  public var events: [TideEvent]

  public init(stationCode: String, fetchedAt: Date = Date(), events: [TideEvent] = []) {
    self.stationCode = stationCode
    self.fetchedAt = fetchedAt
    self.events = events
  }
}
