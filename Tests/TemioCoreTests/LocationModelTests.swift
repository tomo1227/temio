import Foundation
import SwiftData
import Testing

@testable import TemioCore

struct LocationModelTests {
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
  func spotTimeOfDayPersistsAndCanBeCleared() throws {
    let container = try makeContainer()
    let context = makeContext(container)
    let location = Location(
      name: "河口湖", latitude: 35.5086, longitude: 138.7764, timeOfDay: .earlyMorning)
    context.insert(location)
    try context.save()

    let editingContext = makeContext(container)
    let fetched = try #require(try editingContext.fetch(FetchDescriptor<Location>()).first)
    #expect(fetched.timeOfDay == .earlyMorning)

    fetched.timeOfDay = nil
    try editingContext.save()
    let reloaded = try #require(try makeContext(container).fetch(FetchDescriptor<Location>()).first)
    #expect(reloaded.timeOfDay == nil)
  }

  @Test
  func visitHistoryPersistsAcrossYears() throws {
    let context = makeContext(try makeContainer())

    let location = Location(name: "河口湖", latitude: 35.5086, longitude: 138.7764)
    let visit2024 = Visit(location: location, visitedAt: date(2024, 4, 5))
    let visit2025 = Visit(location: location, visitedAt: date(2025, 4, 5))
    context.insert(location)
    context.insert(visit2024)
    context.insert(visit2025)

    try context.save()

    let fetched = try context.fetch(FetchDescriptor<Location>()).first!
    #expect(fetched.visits.count == 2)
  }

  @Test
  func scheduleDoesNotAffectLocationOnDeletion() throws {
    let context = makeContext(try makeContainer())

    let location = Location(name: "元乃隅稲成神社", latitude: 34.2389, longitude: 130.9497)
    let schedule = Schedule(
      location: location, startsAt: date(2026, 1, 1), endsAt: date(2026, 1, 2))
    context.insert(location)
    context.insert(schedule)
    try context.save()

    context.delete(schedule)
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<Location>()).first!
    #expect(fetched.schedules.isEmpty)
    #expect(try context.fetch(FetchDescriptor<Schedule>()).isEmpty)
  }

  @Test
  func tagLinksToMultipleLocations() throws {
    let context = makeContext(try makeContainer())

    let tag = Tag(name: "桜")
    let a = Location(name: "目黒川", latitude: 35.6412, longitude: 139.7103)
    let b = Location(name: "弘前公園", latitude: 40.6075, longitude: 140.4661)
    a.tags.append(tag)
    b.tags.append(tag)
    context.insert(tag)
    context.insert(a)
    context.insert(b)
    try context.save()

    let fetchedLocations = try context.fetch(FetchDescriptor<Location>())
    let fetchedTag = try context.fetch(FetchDescriptor<TemioCore.Tag>()).first!
    #expect(fetchedTag.locations.count == 2)
    #expect(fetchedLocations.first(where: { $0.name == "目黒川" })?.tags.count == 1)
  }

  @Test
  func sharedSourceCanBecomeSpotOrStayInInbox() throws {
    let context = makeContext(try makeContainer())

    let inbox = Source(url: URL(string: "https://x.com/example/status/1")!)
    let spot = Location(
      name: "城ヶ島", latitude: 35.2733, longitude: 139.6345,
      source: Source(url: URL(string: "https://example.com/miura")!))
    context.insert(inbox)
    context.insert(spot)
    try context.save()

    let inboxItems = try context.fetch(FetchDescriptor<Source>()).filter { $0.location == nil }
    #expect(inboxItems.count == 1)
    let fetchedSpot = try context.fetch(FetchDescriptor<Location>()).first!
    #expect(fetchedSpot.source?.url.absoluteString == "https://example.com/miura")
  }

  @Test
  func visitEnvironmentCascadesOnDeletion() throws {
    let context = makeContext(try makeContainer())

    let location = Location(name: "御船山楽園", latitude: 33.2875, longitude: 129.9843)
    let environment = EnvironmentalCondition(
      weatherSummary: "晴れ", temperatureCelsius: 18.0, moonPhaseName: "満月",
      moonIllumination: 1.0, bloomingStatus: "満開")
    let visit = Visit(location: location, visitedAt: date(2026, 3, 28), environment: environment)
    visit.works.append(Photo(kind: .work, assetIdentifier: "asset-1", visit: visit))
    context.insert(location)
    context.insert(visit)
    try context.save()

    context.delete(visit)
    try context.save()

    #expect(try context.fetch(FetchDescriptor<EnvironmentalCondition>()).isEmpty)
    #expect(try context.fetch(FetchDescriptor<Photo>()).isEmpty)
    #expect(try context.fetch(FetchDescriptor<Location>()).count == 1)
  }

  @Test
  func scheduleCanCarryItsOwnTags() throws {
    let context = makeContext(try makeContainer())

    let location = Location(name: "橋立岩", latitude: 33.4611, longitude: 135.8206)
    let sunriseTag = Tag(name: "日の出")
    let schedule = Schedule(
      location: location, startsAt: date(2026, 1, 1), endsAt: date(2026, 1, 1), status: .wantToGo,
      tags: [sunriseTag])
    context.insert(location)
    context.insert(schedule)
    try context.save()

    let fetchedSchedule = try context.fetch(FetchDescriptor<Schedule>()).first!
    #expect(fetchedSchedule.status == .wantToGo)
    #expect(fetchedSchedule.tags.map(\.name) == ["日の出"])
    #expect(try context.fetch(FetchDescriptor<TemioCore.Tag>()).first!.schedules.count == 1)
  }

  @Test
  func tideEventsEmbedIntoEnvironmentAndPrediction() throws {
    let context = makeContext(try makeContainer())

    let high = TideEvent(kind: .high, time: date(2026, 4, 5), levelCentimeters: 120)
    let low = TideEvent(kind: .low, time: date(2026, 4, 5), levelCentimeters: 30)
    let environment = EnvironmentalCondition()
    environment.tideEvents = [high, low]
    let location = Location(name: "千畳敷", latitude: 33.9611, longitude: 135.1831)
    let visit = Visit(location: location, visitedAt: date(2026, 4, 5), environment: environment)
    let prediction = TidePrediction(stationCode: "TK", events: [high, low])
    context.insert(location)
    context.insert(visit)
    context.insert(prediction)
    try context.save()

    let fetchedVisit = try context.fetch(FetchDescriptor<Visit>()).first!
    #expect(fetchedVisit.environment?.tideEvents.count == 2)
    let fetchedPrediction = try context.fetch(FetchDescriptor<TidePrediction>()).first!
    #expect(fetchedPrediction.events.count == 2)
  }

  @Test
  func weatherForecastCacheKeepsHourlyData() throws {
    let context = makeContext(try makeContainer())

    let hour = HourWeather(
      time: date(2026, 4, 5), weatherSummary: "晴れ", temperatureCelsius: 15.0, cloudCover: 0.2,
      windSpeed: 3.0, precipitationChance: 0.1)
    let forecast = WeatherForecast(locationKey: "35.5,138.7", hourly: [hour])
    context.insert(forecast)
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<WeatherForecast>()).first!
    #expect(fetched.hourly == [hour])
    #expect(fetched.hourly.first?.precipitationChance == 0.1)
  }

  private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    return Calendar.current.date(from: components)!
  }
}
