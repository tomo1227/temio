import Foundation

/// 月の位置計算（Meeus「Astronomical Algorithms」第47章低精度式）。
/// 各関数は UNIXエポックからの経過秒を受け取り、内部でユリウス世紀へ変換する。
/// 攝動項のうち主要なもののみを含む。精度は約 10 分角、撮影計画の月出没には十分。
enum MoonPosition {
  /// 月の黄経（度）。地球から見た幾何学的黄経。
  static func eclipticLongitude(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let lp = 218.3164477 + 481267.88123421 * t - 0.0015786 * t * t
    let d = AstroMath.radians(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t)
    let m = AstroMath.radians(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t)
    let mp = AstroMath.radians(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t)
    let f = AstroMath.radians(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t)

    let longitude =
      lp
      + 6.288774 * sin(mp)
      + 1.274027 * sin(2 * d - mp)
      + 0.658314 * sin(2 * d)
      + 0.213618 * sin(2 * mp)
      - 0.185116 * sin(m)
      - 0.114332 * sin(2 * f)
      + 0.058793 * sin(2 * d - 2 * mp)
      + 0.057066 * sin(2 * d - m - mp)
      + 0.053322 * sin(2 * d + mp)
      + 0.045758 * sin(2 * d - m)
      - 0.040923 * sin(m - mp)
      - 0.034720 * sin(d)
      - 0.030383 * sin(m + mp)
      + 0.015327 * sin(2 * d - 2 * f)
      - 0.012528 * sin(mp + 2 * f)
      + 0.010980 * sin(mp - 2 * f)
      + 0.010675 * sin(4 * d - mp)
      + 0.010034 * sin(3 * mp)
      + 0.008548 * sin(4 * d - 2 * mp)
      - 0.007888 * sin(2 * d + m - mp)
      - 0.006766 * sin(2 * d + m)
      - 0.005163 * sin(d - mp)
      + 0.004987 * sin(d + m)
      + 0.004036 * sin(2 * d - m + mp)
      + 0.003994 * sin(2 * d + 2 * mp)
      + 0.003861 * sin(4 * d)
      + 0.003665 * sin(2 * d - 3 * mp)
      - 0.002689 * sin(m - 2 * mp)
      - 0.002602 * sin(2 * d - mp + 2 * f)
      + 0.002390 * sin(2 * d - m - 2 * mp)
      - 0.002348 * sin(d + mp)
      + 0.002236 * sin(d * 2 - 2 * m)
      - 0.002120 * sin(m + 2 * mp)
      + 0.002069 * sin(2 * d - 2 * m - mp)
      - 0.002048 * sin(2 * d + 2 * m - mp)
      - 0.001773 * sin(2 * d + mp - 2 * f)
      - 0.001595 * sin(2 * d + 2 * f)
      + 0.001215 * sin(4 * d - m - mp)
      - 0.001110 * sin(2 * mp + 2 * f)
    return AstroMath.normalized(longitude)
  }

  /// 月の黄緯（度）。
  static func eclipticLatitude(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let d = AstroMath.radians(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t)
    let m = AstroMath.radians(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t)
    let mp = AstroMath.radians(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t)
    let f = AstroMath.radians(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t)

    return 5.128122 * sin(f)
      + 0.280602 * sin(mp + f)
      + 0.277693 * sin(mp - f)
      + 0.173237 * sin(2 * d - f)
      + 0.055413 * sin(2 * d - mp + f)
      + 0.046271 * sin(2 * d - mp - f)
      + 0.032573 * sin(2 * d + f)
      + 0.017198 * sin(2 * mp + f)
      + 0.009266 * sin(2 * d + mp - f)
      + 0.008822 * sin(2 * mp - f)
      + 0.008216 * sin(2 * d - m - f)
      + 0.004324 * sin(2 * d - 2 * mp - f)
      + 0.004200 * sin(2 * d + mp + f)
  }

  /// 地球中心からの月距離（地球半径）。Meeus 表 47.A の距離系列（精度 ±0.04 地球半径）。
  static func distanceInEarthRadii(_ seconds: Double) -> Double {
    let t = AstroMath.julianCenturies(fromUnixSeconds: seconds)
    let d = AstroMath.radians(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t)
    let m = AstroMath.radians(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t)
    let mp = AstroMath.radians(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t)
    let f = AstroMath.radians(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t)

    return
      (385_000_560
      - 20_905_355 * cos(mp)
      - 3_699_111 * cos(2 * d - mp)
      - 2_955_968 * cos(2 * d)
      - 569_925 * cos(2 * mp)
      + 157_631 * cos(m)
      - 3_149 * cos(2 * f)
      + 246_158 * cos(2 * d - 2 * mp)
      - 152_138 * cos(2 * d - m - mp)
      - 170_733 * cos(2 * d + mp)
      - 204_586 * cos(2 * d - m)
      - 129_620 * cos(m - mp)
      + 104_755 * cos(m + mp)
      + 10_321 * cos(2 * d - 2 * f)) / 1000 / 6_378.137
  }

  /// 月の赤道座標（度）。
  static func equatorialCoordinates(_ seconds: Double) -> (
    declination: Double, rightAscension: Double
  ) {
    let lambda = AstroMath.radians(eclipticLongitude(seconds))
    let beta = AstroMath.radians(eclipticLatitude(seconds))
    let epsilon = AstroMath.radians(SunPosition.obliquity(seconds))
    let declination = AstroMath.degrees(
      asin(sin(beta) * cos(epsilon) + cos(beta) * sin(epsilon) * sin(lambda)))
    let rightAscension = AstroMath.degrees(
      atan2(sin(lambda) * cos(epsilon) - tan(beta) * sin(epsilon), cos(lambda)))
    return (declination, rightAscension)
  }

  /// 月の角半径（度）。
  static func angularRadius(_ seconds: Double) -> Double {
    // 月の半径 1,737.4 km を距離で割った角半径。平均距離で約 0.2585 度。
    AstroMath.degrees(1737.4 / (distanceInEarthRadii(seconds) * 6_378.137))
  }

  /// 月の位相角（度）。0 が新月、180 が満月。
  static func phaseAngle(_ seconds: Double) -> Double {
    let elongation = elongation(seconds)
    return elongation
  }

  /// 黄経差（度）。0 が新月、180 が満月、90 が上弦、270 が下弦。
  static func elongation(_ seconds: Double) -> Double {
    let moonLongitude = eclipticLongitude(seconds)
    let sunLongitude = SunPosition.apparentLongitude(seconds)
    return AstroMath.normalized(moonLongitude - sunLongitude)
  }

  /// 月齢（日）。黄経差を 1 日あたり 12.190749 度で割る。
  static func moonAge(_ seconds: Double) -> Double {
    elongation(seconds) / 12.190749
  }

  /// 月の照度（0...1）。黄経差から計算する。0 が新月、1 が満月。
  static func illuminatedFraction(_ seconds: Double) -> Double {
    0.5 * (1 - cos(AstroMath.radians(elongation(seconds))))
  }
}
