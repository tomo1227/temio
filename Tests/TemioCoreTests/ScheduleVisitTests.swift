import Foundation
import SwiftData
import Testing

@testable import TemioCore

/// Phase 3：カレンダー・スケジュール領域のモデル振る舞いを検証する。
struct ScheduleVisitTests {
  private func makeContainer() throws -> ModelContainer {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      Source.self, Photo.self, WeatherForecast.self, TidePrediction.self, TideEvent.self,
      configurations: config
    )
  }

  private func makeContext(_ container: ModelContainer) -> ModelContext {
    let context = ModelContext(container)
    context.autosaveEnabled = false
    return context
  }

  private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    components.hour = hour
    return Calendar.current.date(from: components)!
  }

  @Test
  func sameLocationHoldsVisitsAcrossYears() throws {
    let context = makeContext(try makeContainer())
    let meguro = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(meguro)
    context.insert(Visit(location: meguro, visitedAt: date(2024, 4, 2), rating: 4))
    context.insert(Visit(location: meguro, visitedAt: date(2025, 4, 5), rating: 5))
    context.insert(Visit(location: meguro, visitedAt: date(2026, 3, 30), rating: 3))
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<Location>())
    #expect(fetched.count == 1)
    #expect(fetched[0].visits.count == 3)
    #expect(
      Set(fetched[0].visits.map { Calendar.current.component(.year, from: $0.visitedAt) })
        == Set([2024, 2025, 2026]))
  }

  @Test
  func deletingLocationRemovesItsVisitsAndSchedules() throws {
    let context = makeContext(try makeContainer())
    let meguro = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(meguro)
    context.insert(Visit(location: meguro, visitedAt: date(2026, 4, 5)))
    context.insert(Schedule(location: meguro, startsAt: date(2027, 4, 1), endsAt: date(2027, 4, 2)))
    try context.save()

    context.delete(meguro)
    try context.save()

    #expect(try context.fetch(FetchDescriptor<Visit>()).isEmpty)
    #expect(try context.fetch(FetchDescriptor<Schedule>()).isEmpty)
  }

  @Test
  func scheduleKeepsLocationWhenDeleted() throws {
    let context = makeContext(try makeContainer())
    let meguro = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(meguro)
    let schedule = Schedule(location: meguro, startsAt: date(2027, 4, 1), endsAt: date(2027, 4, 2))
    context.insert(schedule)
    try context.save()

    context.delete(schedule)
    try context.save()

    #expect(try context.fetch(FetchDescriptor<Location>()).map(\.name) == ["目黒川"])
  }

  @Test
  func scheduleKeepsTagsIndependentFromLocation() throws {
    let context = makeContext(try makeContainer())
    let sakura = Tag(name: "桜")
    let meguro = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(sakura)
    context.insert(meguro)
    context.insert(
      Schedule(
        location: meguro, startsAt: date(2027, 4, 1), endsAt: date(2027, 4, 2), tags: [sakura]))
    try context.save()

    let schedule = try context.fetch(FetchDescriptor<Schedule>())[0]
    #expect(schedule.tags.map(\.name) == ["桜"])
    #expect(meguro.tags.isEmpty)
  }

  @Test
  func scheduleOverlappingDayIntervalsAreDetected() throws {
    // カレンダーの日別フィルタと同じ「日単位の重なり」判定を検証する。
    let schedule = Schedule(
      location: Location(name: "弘前公園", latitude: 40.61, longitude: 140.47),
      startsAt: date(2026, 4, 5, hour: 18),
      endsAt: date(2026, 4, 6, hour: 6)
    )
    let interval = DateInterval(start: date(2026, 4, 6), duration: 86_400)
    // カレンダーの日別フィルタと同じ判定：開始か終了のどちらかが日に入れば重なり。
    #expect(interval.contains(schedule.startsAt) || interval.contains(schedule.endsAt))
    #expect(interval.contains(schedule.endsAt))
    let unrelated = Schedule(
      location: Location(name: "城ヶ島", latitude: 35.27, longitude: 139.63),
      startsAt: date(2026, 4, 7, hour: 18),
      endsAt: date(2026, 4, 7, hour: 19)
    )
    #expect(!interval.contains(unrelated.startsAt) && !interval.contains(unrelated.endsAt))
  }

  @Test
  func completedScheduleStaysVisibleAsHistory() throws {
    // 完了してもスポットや訪問履歴は削除しない（仕様 3.4）。
    let context = makeContext(try makeContainer())
    let meguro = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(meguro)
    let completed = Schedule(
      location: meguro, startsAt: date(2026, 4, 1), endsAt: date(2026, 4, 1), status: .completed)
    context.insert(completed)
    context.insert(Visit(location: meguro, visitedAt: date(2026, 4, 1), rating: 5))
    try context.save()

    #expect(completed.status == .completed)
    #expect(try context.fetch(FetchDescriptor<Location>()).count == 1)
    #expect(try context.fetch(FetchDescriptor<Visit>()).count == 1)
  }

  @Test
  func bestSeasonPersistsOnLocation() throws {
    let context = makeContext(try makeContainer())
    let meguro = Location(
      name: "目黒川",
      latitude: 35.64,
      longitude: 139.71,
      bestSeasonStart: date(2026, 3, 25),
      bestSeasonEnd: date(2026, 4, 10)
    )
    context.insert(meguro)
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<Location>())[0]
    #expect(Calendar.current.component(.month, from: fetched.bestSeasonStart!) == 3)
    #expect(Calendar.current.component(.month, from: fetched.bestSeasonEnd!) == 4)
  }
}
