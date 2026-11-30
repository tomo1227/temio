import Foundation

/// 緯度・経度・標高で表した地上の観測地点。
public struct GeoPoint: Hashable, Sendable {
  /// 緯度（度、北緯が正）。
  public var latitude: Double
  /// 経度（度、東経が正）。
  public var longitude: Double
  /// 標高（m）。
  public var elevation: Double

  public init(latitude: Double, longitude: Double, elevation: Double = 0) {
    self.latitude = latitude
    self.longitude = longitude
    self.elevation = elevation
  }
}

/// 天体計算の共通部品。角度は度、時刻は `Date`（UTC）で扱う。
enum AstroMath {
  /// UNIXエポックからの経過秒からユリウス世紀へ変換する。
  static func julianCenturies(fromUnixSeconds t: Double) -> Double {
    (t / 86_400 + 2_440_587.5 - 2_451_545) / 36_525
  }

  /// TDB からの経過ユリウス世紀。
  static func julianCenturies(since t: Date) -> Double {
    julianCenturies(fromUnixSeconds: t.timeIntervalSince1970)
  }

  static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
  static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

  /// 角度を 0..<360 に正規化する。
  static func normalized(_ angle: Double) -> Double {
    let result = angle.truncatingRemainder(dividingBy: 360)
    return result < 0 ? result + 360 : result
  }

  /// ±180 度の範囲に正規化する。
  static func signedNormalized(_ angle: Double) -> Double {
    let result = normalized(angle)
    return result > 180 ? result - 360 : result
  }

  /// `f` の符号が変わる区間を二分法で求める。端点が解なら端点を返す。
  static func bisect(from lower: Date, to upper: Date, _ f: (Date) -> Double) -> Date? {
    var low = lower.timeIntervalSince1970
    var high = upper.timeIntervalSince1970
    var fLow = f(Date(timeIntervalSince1970: low))
    var fHigh = f(Date(timeIntervalSince1970: high))
    if fLow == 0 { return Date(timeIntervalSince1970: low) }
    if fHigh == 0 { return Date(timeIntervalSince1970: high) }
    guard fLow * fHigh < 0 else { return nil }
    while high - low > 0.5 {
      let mid = (low + high) / 2
      let fMid = f(Date(timeIntervalSince1970: mid))
      if fMid == 0 { return Date(timeIntervalSince1970: mid) }
      if fLow * fMid < 0 {
        high = mid
        fHigh = fMid
      } else {
        low = mid
        fLow = fMid
      }
    }
    // 勾配から交点を 1 回補外して秒精度に近づける。
    let slope = (fHigh - fLow) / (high - low)
    if slope != 0 {
      let root = low - fLow / slope
      if root > low - 0.5, root < high + 0.5 {
        return Date(timeIntervalSince1970: root)
      }
    }
    return Date(timeIntervalSince1970: (low + high) / 2)
  }

  /// 区間を走査し、`f` が指定方向へ変化する最初の交点を返す。
  /// `direction` が true なら増加、false なら減少。
  static func crossing(
    from start: Date, to end: Date,
    step stepDays: Double,
    direction: Bool,
    _ f: (Date) -> Double
  ) -> Date? {
    var previous = start
    var previousValue = f(previous)
    while previous < end {
      let next = previous.addingTimeInterval(stepDays * 86_400)
      let clamped = min(next, end)
      let value = f(clamped)
      if previousValue * value <= 0, previousValue != value {
        let rising = value > previousValue
        if rising == direction, let root = bisect(from: previous, to: clamped, f) {
          return root
        }
      }
      previous = clamped
      previousValue = value
    }
    return nil
  }
}
