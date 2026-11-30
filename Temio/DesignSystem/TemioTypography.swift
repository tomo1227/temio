import SwiftUI

/// タイトル・本文・注記のタイポグラフィ。写真を主役にするため本文は控えめに。
public enum TemioTypography {
  /// 画面タイトル（ナビゲーションバー下の大見出し）
  public static let title: Font = .system(.largeTitle, design: .serif, weight: .semibold)
  /// カード内のスポット名など
  public static let heading: Font = .system(.headline, design: .serif)
  /// 標準の本文
  public static let body: Font = .system(.body)
  /// 日付・撮影条件などの補助情報
  public static let caption: Font = .system(.caption, weight: .medium)
  /// バッジ・出典表記などの極小テキスト
  public static let caption2: Font = .system(.caption2, weight: .medium)
}
