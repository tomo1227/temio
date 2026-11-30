import Foundation

/// 月の出・月の入り・月相情報を計算する。
public struct LunarCalculator: Sendable {
  /// 月の距離を km に換算する係数。
  private static let earthRadiusKm = 6_378.137
  /// 月の視半径の基準（km）。
  private static let moonRadiusKm = 1_737.4
  /// 大気差 34′。
  private static let refractionDegrees = 34.0 / 60.0

  /// 計算対象の地点。
  public let location: GeoPoint

  public init(location: GeoPoint) {
    self.location = location
  }

  private var latitudeRadians: Double {
    AstroMath.radians(location.latitude)
  }

  /// 月のジオセントリック高度（度）。
  func altitude(_ t: Double) -> Double {
    let (declination, rightAscension) = MoonPosition.equatorialCoordinates(t)
    let hourAngle = hourAngleRadians(t, rightAscension: rightAscension)
    let sinAlt =
      sin(latitudeRadians) * sin(AstroMath.radians(declination))
      + cos(latitudeRadians) * cos(AstroMath.radians(declination)) * cos(hourAngle)
    return AstroMath.degrees(asin(sinAlt))
  }

  /// 視差を含む月の視高度（度）。parallax を 1 回だけ適用する。
  func apparentAltitude(_ t: Double) -> Double {
    let geo = altitude(t)
    let distanceKm = MoonPosition.distanceInEarthRadii(t) * Self.earthRadiusKm
    let parallax = AstroMath.degrees(asin(Self.earthRadiusKm / distanceKm))
    return geo - parallax * cos(AstroMath.radians(geo))
  }

  /// 月の出・入り閾値。Skyfield / USNO の「上端が大気差込みで地平線」の規約。
  /// 大気差 34′ + 月の視半径（距離依存）。
  private func riseSetThreshold(_ t: Double) -> Double {
    let distanceKm = MoonPosition.distanceInEarthRadii(t) * Self.earthRadiusKm
    return -Self.refractionDegrees - AstroMath.degrees(Self.moonRadiusKm / distanceKm)
  }

  /// 視高度と閾値の差。0 交点が月の出・入り。
  private func riseSetFunction(_ t: Double) -> Double {
    apparentAltitude(t) - riseSetThreshold(t)
  }

  /// 月の出時刻。上がらない日は nil。
  public func moonrise(from dayStart: Date, calendar: Calendar = .current) -> Date? {
    findCrossing(dayStart, calendar: calendar, rising: true)
  }

  /// 月の入り時刻。沈まない日は nil。
  public func moonset(from dayStart: Date, calendar: Calendar = .current) -> Date? {
    findCrossing(dayStart, calendar: calendar, rising: false)
  }

  /// 月齢（日）。新月を 0 とする。
  public func moonAge(_ t: Double) -> Double {
    MoonPosition.moonAge(t)
  }

  /// 月の照度比（0〜1）。
  public func illuminatedFraction(_ t: Double) -> Double {
    MoonPosition.illuminatedFraction(t)
  }

  /// 黄経差（度）から月相を判定する。
  public func phase(at t: Double) -> MoonPhase {
    MoonPhase(elongation: MoonPosition.elongation(t))
  }

  /// 1 日分の月イベントをまとめて返す。
  public func events(from dayStart: Date, calendar: Calendar = .current) -> MoonEvents {
    MoonEvents(
      dayStart: dayStart,
      moonrise: moonrise(from: dayStart, calendar: calendar),
      moonset: moonset(from: dayStart, calendar: calendar),
      age: moonAge(dayStart.timeIntervalSince1970),
      illuminatedFraction: illuminatedFraction(dayStart.timeIntervalSince1970),
      phase: phase(at: dayStart.timeIntervalSince1970)
    )
  }

  private func hourAngleRadians(_ t: Double, rightAscension: Double) -> Double {
    let days = t / 86_400 + 2_440_587.5 - 2_451_545
    let gast = AstroMath.normalized(280.46061837 + 360.98564736629 * days)
    return AstroMath.radians(
      AstroMath.signedNormalized(
        AstroMath.normalized(gast + location.longitude - rightAscension)
      )
    )
  }

  /// 当日 [dayStart, dayStart+1日) の区間で最初の交点を探す。
  private func findCrossing(
    _ dayStart: Date, calendar: Calendar, rising: Bool
  ) -> Date? {
    let dayEnd =
      calendar.date(byAdding: .day, value: 1, to: dayStart)
      ?? dayStart.addingTimeInterval(86_400)
    return AstroMath.crossing(
      from: dayStart, to: dayEnd, step: 600.0 / 86_400, direction: rising
    ) { riseSetFunction($0.timeIntervalSince1970) }
  }
}

/// 1 日分の月イベント。
public struct MoonEvents: Sendable {
  /// 1 日の開始時刻。
  public let dayStart: Date
  /// 月の出時刻。上がらない日は nil。
  public let moonrise: Date?
  /// 月の入り時刻。沈まない日は nil。
  public let moonset: Date?
  /// 月齢（日）。
  public let age: Double
  /// 月の照度比（0〜1）。
  public let illuminatedFraction: Double
  /// 月相。
  public let phase: MoonPhase
}
