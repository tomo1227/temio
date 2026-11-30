import Foundation

/// 太陽の位置計算（Meeus「Astronomical Algorithms」第25章ベース）。
/// 各関数は UNIXエポックからの経過秒を受け取り、内部でユリウス世紀へ変換する。
/// 章動と光行差を含めた見かけの黄道座標を返す。
enum SunPosition {
  /// 幾何平均黄経（度）。
  static func geometricMeanLongitude(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    return 280.46646 + 36000.76983 * t + 0.0003032 * t * t
  }

  /// 平均近点角（度）。
  static func meanAnomaly(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    return 357.52911 + 35999.05029 * t - 0.0001537 * t * t
  }

  /// 太陽中心差（度）。
  static func equationOfCenter(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let m = AstroMath.radians(meanAnomaly(seconds))
    return (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(m)
      + (0.019993 - 0.000101 * t) * sin(2 * m)
      + 0.000289 * sin(3 * m)
  }

  /// 視黄経（度）。
  static func apparentLongitude(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let omega = 125.04 - 1934.136 * t
    return geometricMeanLongitude(seconds) + equationOfCenter(seconds) - 0.00569 - 0.00478
      * sin(AstroMath.radians(omega))
  }

  /// 地球の軌道離心率。
  static func eccentricity(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    return 0.016708634 - 0.000042037 * t - 0.0000001267 * t * t
  }

  /// 均時差（度）。真太陽時 - 平均太陽時。
  static func equationOfTime(_ seconds: Double) -> Double {
    let e = eccentricity(seconds)
    let m = AstroMath.radians(meanAnomaly(seconds))
    let l0 = AstroMath.radians(geometricMeanLongitude(seconds))
    var y = tan(AstroMath.radians(obliquity(seconds)) / 2)
    y *= y
    let equation =
      y * sin(2 * l0) - 2 * e * sin(m) + 4 * e * y * sin(m) * cos(2 * l0)
      - 0.5 * y * y * sin(4 * l0) - 1.25 * e * e * sin(2 * m)
    return AstroMath.degrees(equation)
  }

  /// 黄道傾斜角（度、章動を含む）。
  static func obliquity(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let u = t / 100
    let meanObliquity =
      23.43929111
      - (46.8150 * u + 0.00059 * u * u - 0.001813 * u * u * u) / 3600
    let omega = AstroMath.radians(125.04452 - 1934.136261 * t)
    return meanObliquity + 0.00255556 * cos(omega)
  }

  /// 太陽の赤道座標（度）。章動・光行差を含む見かけの位置。
  static func equatorialCoordinates(_ seconds: Double) -> (
    declination: Double, rightAscension: Double
  ) {
    let lambda = AstroMath.radians(apparentLongitude(seconds))
    let epsilon = AstroMath.radians(obliquity(seconds))
    let declination = AstroMath.degrees(asin(sin(epsilon) * sin(lambda)))
    let rightAscension = AstroMath.degrees(atan2(cos(epsilon) * sin(lambda), cos(lambda)))
    return (declination, rightAscension)
  }
}
