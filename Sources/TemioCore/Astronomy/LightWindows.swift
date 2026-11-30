import Foundation

/// ゴールデンアワー・ブルーアワー。太陽高度の閾値で定義する。
///
/// - ゴールデンアワー: 太陽高度 −4°…+6°
/// - ブルーアワー: 太陽高度 −6°…−4°
public struct LightWindows: Sendable {
  /// ゴールデンアワーの太陽高度下限（度）。
  public static let goldenLowerAltitude = -4.0
  /// ゴールデンアワーの太陽高度上限（度）。
  public static let goldenUpperAltitude = 6.0
  /// ブルーアワーの太陽高度下限（度）。
  public static let blueLowerAltitude = -6.0

  /// 計算対象の地点。
  public let location: GeoPoint

  public init(location: GeoPoint) {
    self.location = location
  }

  private var solarCalculator: SolarCalculator { SolarCalculator(location: location) }

  /// 朝のゴールデンアワー。太陽高度 −4°（上昇）→ +6°（上昇）の区間。
  public func morningGoldenHour(from dayStart: Date, calendar: Calendar = .current) -> DateInterval?
  {
    let start = crossing(threshold: Self.goldenLowerAltitude, rising: true, in: dayStart, calendar)
    let end = crossing(threshold: Self.goldenUpperAltitude, rising: true, in: dayStart, calendar)
    guard let start, let end, start < end else { return nil }
    return DateInterval(start: start, end: end)
  }

  /// 夕のゴールデンアワー。太陽高度 +6°（下降）→ −4°（下降）の区間。
  public func eveningGoldenHour(
    from dayStart: Date, calendar: Calendar = .current
  ) -> DateInterval? {
    let start = crossing(threshold: Self.goldenUpperAltitude, rising: false, in: dayStart, calendar)
    let end = crossing(threshold: Self.goldenLowerAltitude, rising: false, in: dayStart, calendar)
    guard let start, let end, start < end else { return nil }
    return DateInterval(start: start, end: end)
  }

  /// 朝のブルーアワー。太陽高度 −6°（上昇）→ −4°（上昇）の区間。
  public func morningBlueHour(from dayStart: Date, calendar: Calendar = .current) -> DateInterval? {
    let start = crossing(threshold: Self.blueLowerAltitude, rising: true, in: dayStart, calendar)
    let end = crossing(threshold: Self.goldenLowerAltitude, rising: true, in: dayStart, calendar)
    guard let start, let end, start < end else { return nil }
    return DateInterval(start: start, end: end)
  }

  /// 夕のブルーアワー。太陽高度 −4°（下降）→ −6°（下降）の区間。
  public func eveningBlueHour(
    from dayStart: Date, calendar: Calendar = .current
  ) -> DateInterval? {
    let start = crossing(threshold: Self.goldenLowerAltitude, rising: false, in: dayStart, calendar)
    let end = crossing(threshold: Self.blueLowerAltitude, rising: false, in: dayStart, calendar)
    guard let start, let end, start < end else { return nil }
    return DateInterval(start: start, end: end)
  }

  /// 当日 [dayStart, dayStart+1日) の区間で最初の横断を探す。
  private func crossing(
    threshold: Double, rising: Bool, in dayStart: Date, _ calendar: Calendar
  ) -> Date? {
    let dayEnd =
      calendar.date(byAdding: .day, value: 1, to: dayStart)
      ?? dayStart.addingTimeInterval(86_400)
    let calculator = solarCalculator
    return AstroMath.crossing(
      from: dayStart, to: dayEnd, step: 600.0 / 86_400, direction: rising
    ) { calculator.altitude($0.timeIntervalSince1970) - threshold }
  }
}
