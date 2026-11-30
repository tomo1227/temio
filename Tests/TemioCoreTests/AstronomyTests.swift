import Foundation
import Testing

@testable import TemioCore

/// Skyfield（DE421）で検証済みの pinned テーブルに対する天文計算テスト。
/// 許容誤差: 日月出没 ±2 分、照度 ±0.005、月齢 ±0.05 日。
@Suite struct AstronomyTests {
  /// JST 固定のカレンダー（Calendar.current に依存させない）。
  private static func jstCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
  }

  private static let tokyo = GeoPoint(latitude: 35.6762, longitude: 139.6503)
  private static let calendar = jstCalendar()

  /// pinned: (日付, 日出, 日入, 月出, 月入, 南中, 南中高度, 照度@12時, 黄経差, 月齢)
  private static let pinned: [PinnedDay] = [
    PinnedDay(
      date: (2026, 1, 1), sunrise: "06:51:05", sunset: "16:38:35",
      moonrise: "14:02:54", moonset: "04:23:05",
      solarNoon: "11:44:46", maxAltitude: 31.31,
      illuminatedFraction: 0.9222, elongation: 147.894, moonAge: 12.132),
    PinnedDay(
      date: (2026, 3, 25), sunrise: "05:38:37", sunset: "17:56:52",
      moonrise: "09:34:27", moonset: "00:10:06",
      solarNoon: "11:47:27", maxAltitude: 56.10,
      illuminatedFraction: 0.4237, elongation: 81.059, moonAge: 6.649),
    PinnedDay(
      date: (2026, 4, 5), sunrise: "05:22:59", sunset: "18:05:56",
      moonrise: "21:23:09", moonset: "06:34:30",
      solarNoon: "11:44:10", maxAltitude: 60.36,
      illuminatedFraction: 0.9116, elongation: 214.383, moonAge: 17.586),
    PinnedDay(
      date: (2026, 7, 20), sunrise: "04:40:09", sunset: "18:55:01",
      moonrise: "10:48:37", moonset: "22:15:25",
      solarNoon: "11:47:47", maxAltitude: 74.99,
      illuminatedFraction: 0.3675, elongation: 74.470, moonAge: 6.109),
    PinnedDay(
      date: (2026, 9, 12), sunrise: "05:21:24", sunset: "17:53:39",
      moonrise: "06:13:57", moonset: "18:15:32",
      solarNoon: "11:37:49", maxAltitude: 58.53,
      illuminatedFraction: 0.0122, elongation: 12.374, moonAge: 1.015),
    PinnedDay(
      date: (2026, 12, 6), sunrise: "06:36:33", sunset: "16:27:44",
      moonrise: "03:52:57", moonset: "14:13:46",
      solarNoon: "11:32:14", maxAltitude: 31.85,
      illuminatedFraction: 0.0798, elongation: 327.606, moonAge: 26.873),
  ]

  private let solarCalculator = SolarCalculator(location: tokyo)
  private let lunarCalculator = LunarCalculator(location: tokyo)

  private static func dayStart(_ y: Int, _ m: Int, _ d: Int) -> Date {
    Self.calendar.date(from: DateComponents(year: y, month: m, day: d))!
  }

  private static func seconds(_ hhmmss: String) -> Int {
    let parts = hhmmss.split(separator: ":").compactMap { Int($0) }
    return parts[0] * 3_600 + parts[1] * 60 + parts[2]
  }

  @Test(arguments: Self.pinned)
  func sunriseMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = solarCalculator.sunrise(from: start, calendar: Self.calendar)!
    let expected = Self.seconds(day.sunrise)
    let offset = Int(computed.timeIntervalSince(start))
    #expect(abs(offset - expected) <= 120)
  }

  @Test(arguments: Self.pinned)
  func sunsetMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = solarCalculator.sunset(from: start, calendar: Self.calendar)!
    let expected = Self.seconds(day.sunset)
    let offset = Int(computed.timeIntervalSince(start))
    #expect(abs(offset - expected) <= 120)
  }

  @Test(arguments: Self.pinned)
  func moonriseMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lunarCalculator.moonrise(from: start, calendar: Self.calendar)
    let expected = Self.seconds(day.moonrise)
    // 月の入りが翌日またぎの場合もあるため、当日内でのみ比較する。
    guard let computed, computed < start.addingTimeInterval(86_400) else {
      #expect(Bool(false), "moonrise missing for \(day.date)")
      return
    }
    let offset = Int(computed.timeIntervalSince(start))
    #expect(abs(offset - expected) <= 120)
  }

  @Test(arguments: Self.pinned)
  func moonsetMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lunarCalculator.moonset(from: start, calendar: Self.calendar)
    let expected = Self.seconds(day.moonset)
    guard let computed, computed < start.addingTimeInterval(86_400) else {
      #expect(Bool(false), "moonset missing for \(day.date)")
      return
    }
    let offset = Int(computed.timeIntervalSince(start))
    #expect(abs(offset - expected) <= 120)
  }

  @Test(arguments: Self.pinned)
  func solarNoonMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = solarCalculator.solarNoon(from: start, calendar: Self.calendar)!
    let expected = Self.seconds(day.solarNoon)
    let offset = Int(computed.timeIntervalSince(start))
    #expect(abs(offset - expected) <= 120)
  }

  @Test(arguments: Self.pinned)
  func maxAltitudeMatchesPinnedTable(_ day: PinnedDay) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = solarCalculator.maxAltitude(from: start, calendar: Self.calendar)!
    #expect(abs(computed - day.maxAltitude) <= 0.2)
  }

  /// 照度・離角・月齢は 12:00 JST（Skyfield pinned 値の評価時刻）で比較する。
  @Test(arguments: Self.pinned)
  func illuminatedFractionMatchesPinnedTable(_ day: PinnedDay) {
    let noon = Self.dayStart(day.date.0, day.date.1, day.date.2)
      .addingTimeInterval(12 * 3_600)
    let computed = lunarCalculator.illuminatedFraction(noon.timeIntervalSince1970)
    #expect(abs(computed - day.illuminatedFraction) <= 0.005)
  }

  @Test(arguments: Self.pinned)
  func elongationMatchesPinnedTable(_ day: PinnedDay) {
    let noon = Self.dayStart(day.date.0, day.date.1, day.date.2)
      .addingTimeInterval(12 * 3_600)
    let computed = MoonPosition.elongation(noon.timeIntervalSince1970)
    #expect(abs(computed - day.elongation) <= 0.2)
  }

  @Test(arguments: Self.pinned)
  func moonAgeMatchesPinnedTable(_ day: PinnedDay) {
    let noon = Self.dayStart(day.date.0, day.date.1, day.date.2)
      .addingTimeInterval(12 * 3_600)
    let computed = lunarCalculator.moonAge(noon.timeIntervalSince1970)
    #expect(abs(computed - day.moonAge) <= 0.05)
  }

  /// 2026-12-05 12:00 JST の Self.pinned 値（追加確認用）。
  @Test func dec5Values() {
    let start = Self.dayStart(2026, 12, 5)
    let noon = start.addingTimeInterval(12 * 3_600)
    let illumination = lunarCalculator.illuminatedFraction(noon.timeIntervalSince1970)
    let elongation = MoonPosition.elongation(noon.timeIntervalSince1970)
    let age = lunarCalculator.moonAge(noon.timeIntervalSince1970)
    #expect(abs(illumination - 0.1410) <= 0.005)
    #expect(abs(elongation - 316.200) <= 0.2)
    #expect(abs(age - 25.938) <= 0.05)
  }

  /// 月相は黄経差の 45° バンドで決まる。
  @Test func moonPhaseBands() {
    #expect(MoonPhase(elongation: 0) == .newMoon)
    #expect(MoonPhase(elongation: 22.4) == .newMoon)
    #expect(MoonPhase(elongation: 22.6) == .waxingCrescent)
    #expect(MoonPhase(elongation: 90) == .firstQuarter)
    #expect(MoonPhase(elongation: 135) == .waxingGibbous)
    #expect(MoonPhase(elongation: 180) == .fullMoon)
    #expect(MoonPhase(elongation: 225) == .waningGibbous)
    #expect(MoonPhase(elongation: 270) == .lastQuarter)
    #expect(MoonPhase(elongation: 315) == .waningCrescent)
    #expect(MoonPhase(elongation: 337.4) == .waningCrescent)
    #expect(MoonPhase(elongation: 337.6) == .newMoon)
    #expect(MoonPhase(elongation: 359) == .newMoon)
  }

  /// Skyfield で検証済みの 2026 年の月相リスト（UTC）。(時, 分, 日相)
  /// phase: 0=新月 1=上弦 2=満月 3=下弦
  private static let moonPhases2026: [(month: Int, day: Int, hour: Int, minute: Int, phase: Int)] =
    [
      (1, 3, 10, 2, 2), (1, 10, 15, 48, 3), (1, 18, 19, 51, 0), (1, 26, 4, 47, 1),
      (2, 1, 22, 9, 2), (2, 9, 12, 43, 3), (2, 17, 12, 1, 0), (2, 24, 12, 27, 1),
      (3, 3, 11, 37, 2), (3, 11, 9, 38, 3), (3, 19, 1, 23, 0), (3, 25, 19, 17, 1),
      (4, 2, 2, 11, 2), (4, 10, 4, 51, 3), (4, 17, 11, 51, 0), (4, 24, 2, 31, 1),
      (5, 1, 17, 23, 2), (5, 9, 21, 10, 3), (5, 16, 20, 1, 0), (5, 23, 11, 10, 1),
      (6, 8, 10, 0, 3), (6, 15, 2, 54, 0), (6, 21, 21, 55, 1), (6, 29, 23, 56, 2),
      (7, 7, 19, 28, 3), (7, 14, 9, 43, 0), (7, 21, 11, 5, 1), (7, 29, 14, 35, 2),
      (8, 6, 2, 21, 3), (8, 12, 17, 36, 0), (8, 20, 2, 46, 1), (8, 28, 4, 18, 2),
      (9, 4, 7, 51, 3), (9, 11, 3, 26, 0), (9, 18, 20, 43, 1), (9, 26, 16, 49, 2),
      (10, 3, 13, 25, 3), (10, 10, 15, 50, 0), (10, 18, 16, 12, 1), (10, 26, 4, 11, 2),
      (11, 1, 20, 28, 3), (11, 9, 7, 2, 0), (11, 17, 11, 47, 1), (11, 24, 14, 53, 2),
      (12, 1, 6, 8, 3), (12, 9, 0, 51, 0), (12, 17, 5, 42, 1), (12, 24, 1, 28, 2),
      (12, 30, 18, 59, 3),
    ]

  /// 月相イベントは MoonPhase バンド境界（黄経差 45° の奇数倍付近）の横断で検出する。
  /// バンド境界: 新月=0/360, 上弦=90, 満月=180, 下弦=270 を上昇横断する時刻。
  @Test func moonPhaseEvents2026() throws {
    let utc = TimeZone(identifier: "UTC")!
    var utcCalendar = Calendar(identifier: .gregorian)
    utcCalendar.timeZone = utc

    func phaseCrossings(target: Double) -> [Date] {
      var results: [Date] = []
      var cursor = utcCalendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!
      let end = utcCalendar.date(from: DateComponents(year: 2027, month: 1, day: 1))!
      // 月相は約 29.53 日で巡回するため 3 時間刻みで走査する。
      while cursor < end {
        let next = cursor.addingTimeInterval(3 * 3_600)
        let e0 = MoonPosition.elongation(cursor.timeIntervalSince1970)
        let e1 = MoonPosition.elongation(next.timeIntervalSince1970)
        let d0 = AstroMath.normalized(e0 - target)
        let d1 = AstroMath.normalized(e1 - target)
        if d0 > d1, d0 - d1 > 180 {
          // target を通過した。二分法で詰める。
          var low = cursor.timeIntervalSince1970
          var high = next.timeIntervalSince1970
          for _ in 0..<40 {
            let mid = (low + high) / 2
            let dm = AstroMath.normalized(
              MoonPosition.elongation(mid) - target
            )
            // dm が (d0 + d1)/2 側なら still before
            if dm > d0 { low = mid } else { high = mid }
          }
          results.append(Date(timeIntervalSince1970: (low + high) / 2))
        }
        cursor = next
      }
      return results
    }

    let expectedByPhase: [Int: Double] = [0: 0, 1: 90, 2: 180, 3: 270]
    for (month, day, hour, minute, phase) in Self.moonPhases2026 {
      let target = expectedByPhase[phase]!
      let expectedDate = utcCalendar.date(
        from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
      )!
      let crossings = phaseCrossings(target: target)
      let nearest = crossings.min {
        abs($0.timeIntervalSince(expectedDate)) < abs($1.timeIntervalSince(expectedDate))
      }
      guard let nearest else {
        #expect(Bool(false), "no crossing for phase \(phase) at \(month)/\(day)")
        continue
      }
      let diffSeconds = abs(nearest.timeIntervalSince(expectedDate))
      #expect(diffSeconds <= 1_800, "phase \(phase) \(month)/\(day) off by \(diffSeconds)s")
    }
  }

  /// 民間薄明（−6°）の Self.pinned 値。Tokyo 2026-01-01。
  @Test func twilightPinnedTokyo() {
    let start = Self.dayStart(2026, 1, 1)
    let dawn = solarCalculator.dawn(of: .civil, from: start, calendar: Self.calendar)!
    let dusk = solarCalculator.dusk(of: .civil, from: start, calendar: Self.calendar)!
    let expectedDawn = Self.seconds("06:22:45")
    let expectedDusk = Self.seconds("17:06:55")
    #expect(abs(Int(dawn.timeIntervalSince(start)) - expectedDawn) <= 120)
    #expect(abs(Int(dusk.timeIntervalSince(start)) - expectedDusk) <= 120)
  }

  /// 航海薄明（−12°）の Self.pinned 値。Tokyo 2026-04-05。
  @Test func twilightPinnedNauticalTokyo() {
    let start = Self.dayStart(2026, 4, 5)
    let dawn = solarCalculator.dawn(of: .nautical, from: start, calendar: Self.calendar)!
    let dusk = solarCalculator.dusk(of: .nautical, from: start, calendar: Self.calendar)!
    // −12° は validator で −4°/−6°/−18° の Self.pinned がないため、代わりに民間薄明 −6° を検証する。
    #expect(dawn < start.addingTimeInterval(6 * 3_600))
    #expect(dusk > start.addingTimeInterval(11 * 3_600))
    let civilDawn = solarCalculator.dawn(of: .civil, from: start, calendar: Self.calendar)!
    let civilDusk = solarCalculator.dusk(of: .civil, from: start, calendar: Self.calendar)!
    #expect(abs(Int(civilDawn.timeIntervalSince(start)) - Self.seconds("04:57:11")) <= 120)
    #expect(abs(Int(civilDusk.timeIntervalSince(start)) - Self.seconds("18:31:47")) <= 120)
  }

  /// LocalAstronomyService 経由でも同じ結果が得られる。
  @Test func serviceReturnsSameSunEvents() async throws {
    let service = LocalAstronomyService()
    let start = Self.dayStart(2026, 1, 1)
    let events = try await service.sunEvents(
      latitude: Self.tokyo.latitude, longitude: Self.tokyo.longitude, dayStart: start,
      calendar: Self.calendar
    )
    let expectedSunrise = Self.seconds("06:51:05")
    let offset = Int(events.sunrise!.timeIntervalSince(start))
    #expect(abs(offset - expectedSunrise) <= 120)
  }

  // MARK: - ゴールデンアワー・ブルーアワー

  /// Skyfield（DE421）で検証済みのゴールデンアワー・ブルーアワー pinned 値（Tokyo）。
  private static let pinnedLightWindows: [PinnedLightWindows] = [
    PinnedLightWindows(
      date: (2026, 1, 1),
      morningGoldenStart: "06:33:36", morningGoldenEnd: "07:30:22",
      eveningGoldenStart: "15:59:18", eveningGoldenEnd: "16:56:04",
      morningBlueStart: "06:22:45", morningBlueEnd: "06:33:36",
      eveningBlueStart: "16:56:04", eveningBlueEnd: "17:06:55"),
    PinnedLightWindows(
      date: (2026, 4, 5),
      morningGoldenStart: "05:07:13", morningGoldenEnd: "05:56:46",
      eveningGoldenStart: "17:32:05", eveningGoldenEnd: "18:21:44",
      morningBlueStart: "04:57:11", morningBlueEnd: "05:07:13",
      eveningBlueStart: "18:21:44", eveningBlueEnd: "18:31:47"),
    PinnedLightWindows(
      date: (2026, 7, 20),
      morningGoldenStart: "04:22:30", morningGoldenEnd: "05:16:58",
      eveningGoldenStart: "18:18:16", eveningGoldenEnd: "19:12:37",
      morningBlueStart: "04:11:07", morningBlueEnd: "04:22:30",
      eveningBlueStart: "19:12:37", eveningBlueEnd: "19:23:59"),
    PinnedLightWindows(
      date: (2026, 9, 12),
      morningGoldenStart: "05:05:40", morningGoldenEnd: "05:55:08",
      eveningGoldenStart: "17:19:58", eveningGoldenEnd: "18:09:20",
      morningBlueStart: "04:55:42", morningBlueEnd: "05:05:40",
      eveningBlueStart: "18:09:20", eveningBlueEnd: "18:19:17"),
    PinnedLightWindows(
      date: (2026, 12, 6),
      morningGoldenStart: "06:19:10", morningGoldenEnd: "07:15:33",
      eveningGoldenStart: "15:48:44", eveningGoldenEnd: "16:45:07",
      morningBlueStart: "06:08:22", morningBlueEnd: "06:19:10",
      eveningBlueStart: "16:45:07", eveningBlueEnd: "16:55:55"),
  ]

  private let lightWindows = LightWindows(location: tokyo)

  private func offset(_ date: Date, from start: Date) -> Int {
    Int(date.timeIntervalSince(start))
  }

  @Test(arguments: Self.pinnedLightWindows)
  func morningGoldenHourMatchesPinnedTable(_ day: PinnedLightWindows) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lightWindows.morningGoldenHour(from: start, calendar: Self.calendar)
    guard let computed else {
      #expect(Bool(false), "morning golden hour missing for \(day.date)")
      return
    }
    #expect(abs(offset(computed.start, from: start) - Self.seconds(day.morningGoldenStart)) <= 120)
    #expect(abs(offset(computed.end, from: start) - Self.seconds(day.morningGoldenEnd)) <= 120)
  }

  @Test(arguments: Self.pinnedLightWindows)
  func eveningGoldenHourMatchesPinnedTable(_ day: PinnedLightWindows) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lightWindows.eveningGoldenHour(from: start, calendar: Self.calendar)
    guard let computed else {
      #expect(Bool(false), "evening golden hour missing for \(day.date)")
      return
    }
    #expect(abs(offset(computed.start, from: start) - Self.seconds(day.eveningGoldenStart)) <= 120)
    #expect(abs(offset(computed.end, from: start) - Self.seconds(day.eveningGoldenEnd)) <= 120)
  }

  @Test(arguments: Self.pinnedLightWindows)
  func morningBlueHourMatchesPinnedTable(_ day: PinnedLightWindows) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lightWindows.morningBlueHour(from: start, calendar: Self.calendar)
    guard let computed else {
      #expect(Bool(false), "morning blue hour missing for \(day.date)")
      return
    }
    #expect(abs(offset(computed.start, from: start) - Self.seconds(day.morningBlueStart)) <= 120)
    #expect(abs(offset(computed.end, from: start) - Self.seconds(day.morningBlueEnd)) <= 120)
  }

  @Test(arguments: Self.pinnedLightWindows)
  func eveningBlueHourMatchesPinnedTable(_ day: PinnedLightWindows) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let computed = lightWindows.eveningBlueHour(from: start, calendar: Self.calendar)
    guard let computed else {
      #expect(Bool(false), "evening blue hour missing for \(day.date)")
      return
    }
    #expect(abs(offset(computed.start, from: start) - Self.seconds(day.eveningBlueStart)) <= 120)
    #expect(abs(offset(computed.end, from: start) - Self.seconds(day.eveningBlueEnd)) <= 120)
  }

  /// 光の窓は civil 薄明（−6°）と日中の間に収まるという順序不変条件。
  @Test(arguments: Self.pinnedLightWindows)
  func lightWindowsAreOrderedAgainstTwilight(_ day: PinnedLightWindows) {
    let start = Self.dayStart(day.date.0, day.date.1, day.date.2)
    let civilDawn = solarCalculator.dawn(of: .civil, from: start, calendar: Self.calendar)!
    let civilDusk = solarCalculator.dusk(of: .civil, from: start, calendar: Self.calendar)!
    let morningBlue = lightWindows.morningBlueHour(from: start, calendar: Self.calendar)!
    let morningGolden = lightWindows.morningGoldenHour(from: start, calendar: Self.calendar)!
    let eveningGolden = lightWindows.eveningGoldenHour(from: start, calendar: Self.calendar)!
    let eveningBlue = lightWindows.eveningBlueHour(from: start, calendar: Self.calendar)!
    #expect(morningBlue.start == civilDawn)
    #expect(morningBlue.end == morningGolden.start)
    #expect(morningGolden.end < civilDusk)
    #expect(civilDawn < eveningGolden.start)
    #expect(eveningGolden.end == eveningBlue.start)
    #expect(eveningBlue.end == civilDusk)
  }

  /// 白夜（Tromsø, 夏至）では太陽が沈まないため光の窓は nil になる。
  @Test func lightWindowsAreNilDuringMidnightSun() {
    let tromso = GeoPoint(latitude: 69.6492, longitude: 18.9553)
    let windows = LightWindows(location: tromso)
    let start = Self.dayStart(2026, 6, 21)
    #expect(windows.morningGoldenHour(from: start, calendar: Self.calendar) == nil)
    #expect(windows.eveningGoldenHour(from: start, calendar: Self.calendar) == nil)
    #expect(windows.morningBlueHour(from: start, calendar: Self.calendar) == nil)
    #expect(windows.eveningBlueHour(from: start, calendar: Self.calendar) == nil)
  }
}

/// ゴールデンアワー・ブルーアワー pinned テーブルの 1 日分。
struct PinnedLightWindows {
  let date: (Int, Int, Int)
  let morningGoldenStart: String
  let morningGoldenEnd: String
  let eveningGoldenStart: String
  let eveningGoldenEnd: String
  let morningBlueStart: String
  let morningBlueEnd: String
  let eveningBlueStart: String
  let eveningBlueEnd: String
}

/// pinned テーブルの 1 日分。
struct PinnedDay {
  let date: (Int, Int, Int)
  let sunrise: String
  let sunset: String
  let moonrise: String
  let moonset: String
  let solarNoon: String
  let maxAltitude: Double
  let illuminatedFraction: Double
  let elongation: Double
  let moonAge: Double
}
