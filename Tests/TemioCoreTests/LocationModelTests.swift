import Foundation
import SwiftData
import Testing

@testable import TemioCore

struct LocationModelTests {
  @Test
  func visitHistoryPersistsAcrossYears() throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      configurations: config
    )
    let context = ModelContext(container)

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
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      configurations: config
    )
    let context = ModelContext(container)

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
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(
      for: Location.self, Visit.self, Schedule.self, Tag.self, EnvironmentalCondition.self,
      configurations: config
    )
    let context = ModelContext(container)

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

  private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    return Calendar.current.date(from: components)!
  }
}
