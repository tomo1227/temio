import Foundation
import SwiftData

/// 満潮 / 干潮の1イベント。EnvironmentalCondition や TidePrediction の要素として保存する。
@Model
public final class TideEvent {
  /// 満潮 / 干潮の種別。
  public var kind: TideEventKind
  public var time: Date
  /// 潮位（cm）。
  public var levelCentimeters: Double

  public var condition: EnvironmentalCondition?
  public var prediction: TidePrediction?

  public init(
    kind: TideEventKind,
    time: Date,
    levelCentimeters: Double,
    condition: EnvironmentalCondition? = nil,
    prediction: TidePrediction? = nil
  ) {
    self.kind = kind
    self.time = time
    self.levelCentimeters = levelCentimeters
    self.condition = condition
    self.prediction = prediction
  }
}

/// 潮汐イベントの種別。
public enum TideEventKind: String, Codable, CaseIterable, Identifiable, Sendable {
  case high
  case low

  public var id: String { rawValue }
}
