import Foundation
import SwiftData
import Testing

@testable import TemioCore

@Suite struct TideServiceTests {
  static func makeContainer() throws -> ModelContainer {
    let schema = Schema([
      Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      Source.self, Photo.self, WeatherForecast.self, TidePrediction.self, TideEvent.self,
    ])
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(for: schema, configurations: [configuration])
  }

  static func makeContext() throws -> ModelContext {
    let context = ModelContext(try Self.makeContainer())
    context.autosaveEnabled = false
    return context
  }

  static func jstCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
  }

  static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
    Self.jstCalendar().date(
      from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
    )!
  }

  /// 合成潮位配列: テスト用の決定的データは各テストで直接リテラル構築する。

  // MARK: - TideExtrema

  @Test func extractFindsSingleHighAndLow() {
    var tide = [Int](repeating: 100, count: 1440)
    // 04:00 (分 240) 干潮 20cm、11:00 (分 660) 満潮 180cm、17:00 (分 1020) 干潮 40cm
    for m in 0..<1440 {
      switch m {
      case 0..<240: tide[m] = 100 - (100 - 20) * m / 240
      case 240..<660: tide[m] = 20 + (180 - 20) * (m - 240) / 420
      case 660..<1020: tide[m] = 180 - (180 - 40) * (m - 660) / 360
      default: tide[m] = 40 + (100 - 40) * (m - 1020) / 420
      }
    }
    let events = TideExtrema.extract(from: tide)
    #expect(events.count == 3)
    #expect(events[0].kind == .low)
    #expect(events[0].minute == 240)
    #expect(events[1].kind == .high)
    #expect(events[1].minute == 660)
    #expect(events[2].kind == .low)
    #expect(events[2].minute == 1020)
  }

  @Test func extractRejectsSmallRipples() {
    // 振幅 5cm の揺らぎはプロミネンスしきい値 (10cm) 未満で除外される。
    var tide = [Int](repeating: 100, count: 1440)
    for m in 0..<1440 where m % 60 == 0 {
      tide[m] = (m / 60) % 2 == 0 ? 105 : 95
    }
    let events = TideExtrema.extract(from: tide)
    #expect(events.isEmpty)
  }

  @Test func extractHandlesPlateauAsSingleEvent() {
    // 6 時間同潮位の高原は 1 イベントにまとまる（のっぺり端の誤検出を防ぐ）。
    var tide = [Int](repeating: 100, count: 1440)
    for m in 300..<900 { tide[m] = 180 }
    let events = TideExtrema.extract(from: tide)
    #expect(events.count == 1)
    #expect(events[0].kind == .high)
  }

  @Test func extractMergesCloseSameKindPeaksKeepingDeeper() {
    // 90 分間隔の同種ピークは深い方（低い方）を残す。
    var tide = [Int](repeating: 100, count: 1440)
    tide[600] = 160  // ピーク 1
    tide[690] = 140  // ピーク 2（90 分後、低い）
    let events = TideExtrema.extract(from: tide)
    let highs = events.filter { $0.kind == .high }
    #expect(highs.count == 1)
    #expect(highs[0].level == 160)
  }

  @Test func extractReturnsEmptyForShortArray() {
    #expect(TideExtrema.extract(from: [100, 120]).isEmpty)
    #expect(TideExtrema.extract(from: []).isEmpty)
  }

  // MARK: - TideStation

  @Test func nearestStationPicksClosest() {
    let tokyo = GeoPoint(latitude: 35.68, longitude: 139.69)
    #expect(TideStation.nearest(to: tokyo)?.code == "0941")
    let karatsu = GeoPoint(latitude: 33.45, longitude: 130.0)
    #expect(TideStation.nearest(to: karatsu)?.code == "4101")
  }

  // MARK: - MsilTideService

  @Test func emptyApiKeyReturnsNoEvents() async throws {
    let service = MsilTideService(apiKey: "")
    let events = try await service.tideEvents(
      latitude: 33.45, longitude: 129.97, dayStart: Self.date(2026, 4, 5),
      calendar: Self.jstCalendar()
    )
    #expect(events.isEmpty)
  }

  @Test func attributionIsPresent() {
    #expect(MsilTideService.attribution.contains("海しる"))
    #expect(MsilTideService.attribution.contains("海上保安庁"))
  }

  // MARK: - TidePredictionCache

  @Test func cacheStoresAndFetchesPrediction() throws {
    let context = try Self.makeContext()
    let day = Self.date(2026, 4, 5)
    let events = [
      TideEvent(kind: .high, time: day.addingTimeInterval(11 * 3600), levelCentimeters: 187),
      TideEvent(kind: .low, time: day.addingTimeInterval(17 * 3600), levelCentimeters: 17),
    ]
    try TidePredictionCache.store(
      events, stationCode: "4101", fetchedAt: day, in: context
    )
    let fetched = try TidePredictionCache.prediction(
      stationCode: "4101", dayStart: day, now: day.addingTimeInterval(1800), in: context
    )
    #expect(fetched?.stationCode == "4101")
    #expect(fetched?.events.count == 2)
  }

  @Test func cacheRejectsStalePrediction() throws {
    let context = try Self.makeContext()
    let day = Self.date(2026, 4, 5)
    try TidePredictionCache.store(
      [TideEvent(kind: .high, time: day, levelCentimeters: 100)],
      stationCode: "4101", fetchedAt: day.addingTimeInterval(-3600 * 30), in: context
    )
    let fetched = try TidePredictionCache.prediction(
      stationCode: "4101", dayStart: day, now: day, in: context
    )
    #expect(fetched == nil)
  }

  @Test func cacheRejectsPredictionForOtherDay() throws {
    let context = try Self.makeContext()
    let day = Self.date(2026, 4, 5)
    let otherDay = Self.date(2026, 4, 10)
    try TidePredictionCache.store(
      [TideEvent(kind: .high, time: otherDay, levelCentimeters: 100)],
      stationCode: "4101", fetchedAt: day, in: context
    )
    let fetched = try TidePredictionCache.prediction(
      stationCode: "4101", dayStart: day, now: day.addingTimeInterval(60), in: context
    )
    #expect(fetched == nil)
  }

  @Test func cacheOverwritesSameStationAndDay() throws {
    let context = try Self.makeContext()
    let day = Self.date(2026, 4, 5)
    try TidePredictionCache.store(
      [TideEvent(kind: .high, time: day, levelCentimeters: 100)],
      stationCode: "4101", fetchedAt: day, in: context
    )
    try TidePredictionCache.store(
      [
        TideEvent(kind: .high, time: day, levelCentimeters: 187),
        TideEvent(kind: .low, time: day.addingTimeInterval(6 * 3600), levelCentimeters: 17),
      ],
      stationCode: "4101", fetchedAt: day.addingTimeInterval(60), in: context
    )
    let count = try context.fetchCount(FetchDescriptor<TidePrediction>())
    #expect(count == 1)
    let fetched = try TidePredictionCache.prediction(
      stationCode: "4101", dayStart: day, now: day.addingTimeInterval(120), in: context
    )
    // リレーションの格納順は保証されないため時刻順に並べて比較する
    let sorted = (fetched?.events ?? []).sorted { $0.time < $1.time }
    #expect(sorted.count == 2)
    #expect(sorted.first?.levelCentimeters == 187)
  }
}
