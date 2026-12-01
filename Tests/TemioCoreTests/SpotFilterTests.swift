import Foundation
import SwiftData
import Testing

@testable import TemioCore

struct SpotFilterTests {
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

  @Test
  func emptyFilterKeepsAllLocations() throws {
    let context = makeContext(try makeContainer())
    let cherry = Location(name: "目黒川", latitude: 35.64, longitude: 139.71, category: .flowersPlants)
    let sea = Location(name: "城ヶ島", latitude: 35.27, longitude: 139.63, category: .seaWater)
    context.insert(cherry)
    context.insert(sea)
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<Location>())
    let filtered = SpotFilter().apply(to: fetched)

    #expect(filtered.count == 2)
    #expect(SpotFilter().isEmpty)
  }

  @Test
  func categoryFilterNarrowsResults() throws {
    let context = makeContext(try makeContainer())
    let cherry = Location(name: "目黒川", latitude: 35.64, longitude: 139.71, category: .flowersPlants)
    let sea = Location(name: "城ヶ島", latitude: 35.27, longitude: 139.63, category: .seaWater)
    context.insert(cherry)
    context.insert(sea)
    try context.save()

    let filter = SpotFilter(categories: [.flowersPlants])
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))

    #expect(filtered.map(\.name) == ["目黒川"])
    #expect(!filter.isEmpty)
  }

  @Test
  func timeOfDayFilterMatchesAnySelectedPeriodAndExcludesUnsetSpots() {
    let coast = Location(name: "城ヶ島", latitude: 35.27, longitude: 139.63, timeOfDay: .evening)
    let city = Location(name: "横浜", latitude: 35.45, longitude: 139.63, timeOfDay: .night)
    let lake = Location(name: "河口湖", latitude: 35.51, longitude: 138.78, timeOfDay: .morning)
    let park = Location(name: "弘前公園", latitude: 40.61, longitude: 140.47)
    let locations = [coast, city, lake, park]
    let filter = SpotFilter(timesOfDay: [.evening, .night])

    #expect(!filter.isEmpty)
    #expect(filter.apply(to: locations).map(\.name) == [coast.name, city.name])
    #expect(SpotFilter().apply(to: locations).count == 4)
  }

  @Test
  func timeOfDayFilterUsesSpotTimeRatherThanScheduleStart() throws {
    let context = makeContext(try makeContainer())
    let location = Location(
      name: "千畳敷", latitude: 33.96, longitude: 135.18, timeOfDay: .evening)
    let schedule = Schedule(
      location: location, startsAt: date(2026, 1, 1), endsAt: date(2026, 1, 2))
    context.insert(location)
    context.insert(schedule)
    try context.save()

    #expect(SpotFilter(timesOfDay: [.evening]).visibleSchedules(of: location) == [schedule])
    #expect(SpotFilter(timesOfDay: [.morning]).visibleSchedules(of: location).isEmpty)
  }

  @Test
  func anyTagMatchAcceptsPartialSelection() throws {
    let context = makeContext(try makeContainer())
    let sakura = Tag(name: "桜")
    let sunrise = Tag(name: "日の出")
    let cherry = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    cherry.tags.append(sakura)
    let cape = Location(name: "橋立岩", latitude: 33.46, longitude: 135.82)
    cape.tags.append(sunrise)
    context.insert(sakura)
    context.insert(sunrise)
    context.insert(cherry)
    context.insert(cape)
    try context.save()

    let filter = SpotFilter(tagNames: ["桜", "日の出"], tagMatch: .any)
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))

    #expect(filtered.count == 2)
  }

  @Test
  func allTagMatchRequiresEveryTag() throws {
    let context = makeContext(try makeContainer())
    let sakura = Tag(name: "桜")
    let sunrise = Tag(name: "日の出")
    let both = Location(name: "弘前公園", latitude: 40.61, longitude: 140.47)
    both.tags.append(contentsOf: [sakura, sunrise])
    let onlySakura = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    onlySakura.tags.append(sakura)
    context.insert(sakura)
    context.insert(sunrise)
    context.insert(both)
    context.insert(onlySakura)
    try context.save()

    let filter = SpotFilter(tagNames: ["桜", "日の出"], tagMatch: .all)
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))

    #expect(filtered.map(\.name) == ["弘前公園"])
  }

  @Test
  func yearRangeKeepsSpotsWithVisitOrScheduleInThatYear() throws {
    let context = makeContext(try makeContainer())
    let visited2026 = Location(name: "目黒川", latitude: 35.64, longitude: 139.71)
    context.insert(Visit(location: visited2026, visitedAt: date(2026, 4, 5)))
    let scheduled2027 = Location(name: "弘前公園", latitude: 40.61, longitude: 140.47)
    context.insert(
      Schedule(location: scheduled2027, startsAt: date(2027, 4, 20), endsAt: date(2027, 4, 21)))
    let unrelated = Location(name: "城ヶ島", latitude: 35.27, longitude: 139.63)
    context.insert(unrelated)
    context.insert(visited2026)
    context.insert(scheduled2027)
    try context.save()

    let filter = SpotFilter(dateRange: .year(2026))
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))

    #expect(filtered.map(\.name) == ["目黒川"])
  }

  @Test
  func completedSchedulesAreHiddenByDefault() throws {
    let context = makeContext(try makeContainer())
    let location = Location(name: "千畳敷", latitude: 33.96, longitude: 135.18)
    context.insert(location)
    let completed = Schedule(
      location: location, startsAt: date(2026, 1, 1), endsAt: date(2026, 1, 1), status: .completed)
    context.insert(completed)
    try context.save()

    // 完了予定はスポット自体を消さない。撮影予定の表示（visibleSchedules）から隠れる。
    let filtered = SpotFilter().apply(to: try context.fetch(FetchDescriptor<Location>()))
    #expect(filtered.map(\.name) == ["千畳敷"])
    #expect(SpotFilter().visibleSchedules(of: filtered[0]).isEmpty)
  }

  @Test
  func completedSchedulesCanBeShownByDisablingHideOption() throws {
    let context = makeContext(try makeContainer())
    let location = Location(name: "千畳敷", latitude: 33.96, longitude: 135.18)
    context.insert(location)
    let completed = Schedule(
      location: location, startsAt: date(2026, 1, 1), endsAt: date(2026, 1, 1), status: .completed)
    context.insert(completed)
    try context.save()

    let filter = SpotFilter(hidesCompletedSchedules: false)
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))

    #expect(filtered.map(\.name) == ["千畳敷"])
    #expect(filter.visibleSchedules(of: filtered[0]).count == 1)
  }

  @Test
  func scheduleStatusFilterSelectsOnlyMatchingSchedules() throws {
    let context = makeContext(try makeContainer())
    let location = Location(name: "元乃隅稲成神社", latitude: 34.24, longitude: 130.95)
    context.insert(location)
    context.insert(
      Schedule(
        location: location, startsAt: date(2026, 5, 1), endsAt: date(2026, 5, 1),
        status: .wantToGo))
    context.insert(
      Schedule(
        location: location, startsAt: date(2026, 6, 1), endsAt: date(2026, 6, 1),
        status: .planned))
    try context.save()

    let filter = SpotFilter(scheduleStatuses: [.planned])
    let filtered = filter.apply(to: try context.fetch(FetchDescriptor<Location>()))
    let visible = filter.visibleSchedules(of: location)

    #expect(filtered.count == 1)
    #expect(visible.map(\.status) == [.planned])
  }

  @Test
  func visibleSchedulesRespectsDateRangeAndCompletion() throws {
    let context = makeContext(try makeContainer())
    let location = Location(name: "御船山楽園", latitude: 33.29, longitude: 129.98)
    context.insert(location)
    context.insert(
      Schedule(
        location: location, startsAt: date(2026, 3, 28), endsAt: date(2026, 3, 28),
        status: .completed))
    context.insert(
      Schedule(location: location, startsAt: date(2027, 3, 28), endsAt: date(2027, 3, 29)))
    try context.save()

    let filter = SpotFilter(dateRange: .year(2026))
    let visible = filter.visibleSchedules(of: location)

    #expect(visible.isEmpty)
  }

  private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    return Calendar.current.date(from: components)!
  }
}
