import Foundation

/// 日の出・日の入り・薄明・南中時刻を計算する。
public struct SolarCalculator: Sendable {
  /// 高度の定数。大気差 34′ + 視半径 16′。
  private static let riseSetThreshold = -0.8333

  /// 薄明の定義（太陽高度の閾値、度）。
  public enum Twilight: String, CaseIterable, Sendable {
    /// 民間薄明。太陽高度 −6°。
    case civil
    /// 航海薄明。太陽高度 −12°。
    case nautical
    /// 天文薄明。太陽高度 −18°。
    case astronomical

    /// 朝夕共通の太陽高度閾値（度）。
    var altitudeThreshold: Double {
      switch self {
      case .civil: -6
      case .nautical: -12
      case .astronomical: -18
      }
    }
  }

  /// 計算対象の地点。
  public let location: GeoPoint

  public init(location: GeoPoint) {
    self.location = location
  }

  private var latitudeRadians: Double {
    AstroMath.radians(location.latitude)
  }

  /// 太陽のジオセントリック高度（度）。
  func altitude(_ t: Double) -> Double {
    let (declination, rightAscension) = SunPosition.equatorialCoordinates(t)
    let hourAngle = hourAngleRadians(t, rightAscension: rightAscension)
    let sinAlt =
      sin(latitudeRadians) * sin(AstroMath.radians(declination))
      + cos(latitudeRadians) * cos(AstroMath.radians(declination)) * cos(hourAngle)
    return AstroMath.degrees(asin(sinAlt))
  }

  /// グリニッジ平均恒星時（度）。章動を省略（誤差 1.5 秒未満）。
  private func greenwichSiderealTime(_ t: Double) -> Double {
    let days = t / 86_400 + 2_440_587.5 - 2_451_545
    return AstroMath.normalized(280.46061837 + 360.98564736629 * days)
  }

  /// 符号付き時角（ラジアン）。
  private func hourAngleRadians(_ t: Double, rightAscension: Double) -> Double {
    AstroMath.radians(
      AstroMath.signedNormalized(
        AstroMath.normalized(greenwichSiderealTime(t) + location.longitude - rightAscension)
      )
    )
  }

  /// 現地タイムゾーンでの 1 日の開始時刻。
  public static func dayStart(of date: Date, calendar: Calendar) -> Date {
    calendar.startOfDay(for: date)
  }

  /// 日の出時刻。太陽が昇らない日は nil。
  public func sunrise(from dayStart: Date, calendar: Calendar = .current) -> Date? {
    findCrossing(dayStart, calendar: calendar, function: riseSetFunction, rising: true)
  }

  /// 日の入り時刻。太陽が沈まない日は nil。
  public func sunset(from dayStart: Date, calendar: Calendar = .current) -> Date? {
    findCrossing(dayStart, calendar: calendar, function: riseSetFunction, rising: false)
  }

  /// 朝の薄明開始時刻（太陽が閾値を上昇で横切る時刻）。
  public func dawn(
    of twilight: Twilight, from dayStart: Date, calendar: Calendar = .current
  ) -> Date? {
    findCrossing(
      dayStart, calendar: calendar,
      function: thresholdFunction(twilight.altitudeThreshold), rising: true
    )
  }

  /// 夕の薄明終了時刻（太陽が閾値を下降で横切る時刻）。
  public func dusk(
    of twilight: Twilight, from dayStart: Date, calendar: Calendar = .current
  ) -> Date? {
    findCrossing(
      dayStart, calendar: calendar,
      function: thresholdFunction(twilight.altitudeThreshold), rising: false
    )
  }

  /// 南中時刻。時角が 0 を上昇で横切る点。極昼・極夜では nil。
  public func solarNoon(from dayStart: Date, calendar: Calendar = .current) -> Date? {
    findCrossing(dayStart, calendar: calendar, function: signedHourAngle, rising: true)
  }

  /// 南中時の太陽高度（度）。南中時刻が求まらない日は nil。
  public func maxAltitude(from dayStart: Date, calendar: Calendar = .current) -> Double? {
    guard let noon = solarNoon(from: dayStart, calendar: calendar) else { return nil }
    return altitude(noon.timeIntervalSince1970)
  }

  /// 1 日分の太陽イベントをまとめて返す。
  public func events(from dayStart: Date, calendar: Calendar = .current) -> SunEvents {
    let twilight = Dictionary(
      uniqueKeysWithValues: Twilight.allCases.map { twilight -> (Twilight, TwilightEvents) in
        let morning = dawn(of: twilight, from: dayStart, calendar: calendar)
        let evening = dusk(of: twilight, from: dayStart, calendar: calendar)
        return (twilight, TwilightEvents(morning: morning, evening: evening))
      }
    )
    return SunEvents(
      dayStart: dayStart,
      sunrise: sunrise(from: dayStart, calendar: calendar),
      sunset: sunset(from: dayStart, calendar: calendar),
      twilight: twilight,
      solarNoon: solarNoon(from: dayStart, calendar: calendar),
      maxAltitude: maxAltitude(from: dayStart, calendar: calendar)
    )
  }

  private func riseSetFunction(_ t: Double) -> Double {
    altitude(t) - Self.riseSetThreshold
  }

  private func thresholdFunction(_ threshold: Double) -> (Double) -> Double {
    { t in altitude(t) - threshold }
  }

  private func signedHourAngle(_ t: Double) -> Double {
    let (_, rightAscension) = SunPosition.equatorialCoordinates(t)
    return AstroMath.signedNormalized(
      AstroMath.normalized(greenwichSiderealTime(t) + location.longitude - rightAscension)
    )
  }

  /// 当日 [dayStart, dayStart+1日) の区間で最初の交点を探す。
  private func findCrossing(
    _ dayStart: Date, calendar: Calendar,
    function: (Double) -> Double, rising: Bool
  ) -> Date? {
    let dayEnd =
      calendar.date(byAdding: .day, value: 1, to: dayStart)
      ?? dayStart.addingTimeInterval(86_400)
    return AstroMath.crossing(
      from: dayStart, to: dayEnd, step: 600.0 / 86_400, direction: rising
    ) { function($0.timeIntervalSince1970) }
  }
}

/// 1 日分の太陽イベント。
public struct SunEvents: Sendable {
  /// 1 日の開始時刻。
  public let dayStart: Date
  /// 日の出時刻。昇らない日は nil。
  public let sunrise: Date?
  /// 日の入り時刻。沈まない日は nil。
  public let sunset: Date?
  /// 3 種の薄明。
  public let twilight: [SolarCalculator.Twilight: TwilightEvents]
  /// 南中時刻。
  public let solarNoon: Date?
  /// 南中時の太陽高度（度）。
  public let maxAltitude: Double?
}

/// 1 種の薄明の朝夕時刻。
public struct TwilightEvents: Sendable {
  /// 薄明開始（朝）時刻。
  public let morning: Date?
  /// 薄明終了（夕）時刻。
  public let evening: Date?
}
