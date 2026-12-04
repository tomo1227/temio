import Foundation
import TemioCore

/// 自然情報の共通整形処理。
enum NaturalInfoFormatting {
  /// 時刻を「6:32」形式で整形する。
  static func time(_ date: Date) -> String {
    date.formatted(.dateTime.hour().minute().locale(Locale(identifier: "ja_JP")))
  }

  /// DateInterval を「6:32 – 7:18」形式で整形する。
  static func interval(_ interval: DateInterval) -> String {
    "\(time(interval.start)) – \(time(interval.end))"
  }

  /// 比率を「62%」形式で整形する。
  static func percent(_ fraction: Double) -> String {
    "\(Int((fraction * 100).rounded()))%"
  }

  /// 月齢を「14.8」形式で整形する。
  static func moonAge(_ age: Double) -> String {
    String(format: "%.1f", age)
  }

  /// 気温を「12.3°C」形式で整形する。
  static func temperature(_ celsius: Double) -> String {
    String(format: "%.1f°C", celsius)
  }
}
