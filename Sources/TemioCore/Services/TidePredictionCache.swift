import Foundation
import SwiftData

/// 海しる API の取得結果を TidePrediction（TTL キャッシュ）に保存する
/// SwiftData 操作。WeatherForecastCache と同じパターン。
public struct TidePredictionCache {
  /// TTL: 予測値は日替わりデータなので 6 時間。呼び出し数を抑える。
  public static let timeToLive: TimeInterval = 6 * 60 * 60

  /// キャッシュが有効（TTL 内で、指定日のイベントを含む）かを判定する。
  public static func isFresh(
    _ prediction: TidePrediction, dayStart: Date, now: Date
  ) -> Bool {
    let age = now.timeIntervalSince(prediction.fetchedAt)
    guard age >= 0, age < timeToLive else { return false }
    return !prediction.events.isEmpty
  }

  /// stationCode に一致する予測を取り出す。
  public static func prediction(
    stationCode: String, in context: ModelContext
  ) throws -> TidePrediction? {
    var descriptor = FetchDescriptor<TidePrediction>(
      predicate: #Predicate { $0.stationCode == stationCode }
    )
    descriptor.fetchLimit = 1
    return try context.fetch(descriptor).first
  }

  /// TTL 内で指定日のイベントを含む予測を返す。それ以外は nil。
  public static func prediction(
    stationCode: String, dayStart: Date, now: Date, in context: ModelContext
  ) throws -> TidePrediction? {
    guard let cached = try prediction(stationCode: stationCode, in: context) else { return nil }
    guard isFresh(cached, dayStart: dayStart, now: now) else { return nil }
    let dayEnd =
      Calendar.current.date(
        byAdding: .day, value: 1, to: dayStart
      ) ?? dayStart.addingTimeInterval(86400)
    guard cached.events.contains(where: { $0.time >= dayStart && $0.time < dayEnd }) else {
      return nil
    }
    return cached
  }

  /// 予測をキャッシュに保存する。同地点の既存レコードは上書きする。
  @discardableResult
  public static func store(
    _ events: [TideEvent], stationCode: String, fetchedAt: Date, in context: ModelContext
  ) throws -> TidePrediction {
    if let existing = try prediction(stationCode: stationCode, in: context) {
      existing.fetchedAt = fetchedAt
      existing.events = events
      for event in events { event.prediction = existing }
      try context.save()
      return existing
    }
    let fresh = TidePrediction(stationCode: stationCode, fetchedAt: fetchedAt, events: events)
    context.insert(fresh)
    try context.save()
    return fresh
  }
}
