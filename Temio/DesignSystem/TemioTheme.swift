import SwiftUI

/// 一貫したスペーシング・角丸・プレスフィードバックを提供するテーマ定数。
public enum TemioTheme {
  public enum Spacing {
    /// 関連する要素同士の間隔
    public static let tight: CGFloat = 8
    /// グループ内の標準間隔
    public static let standard: CGFloat = 12
    /// セクション間の間隔
    public static let section: CGFloat = 24
    /// 画面端のマージン
    public static let edge: CGFloat = 16
  }

  public enum CornerRadius {
    /// 小さな部品（チップ・バッジ）
    public static let chip: CGFloat = 8
    /// カード
    public static let card: CGFloat = 16
    /// シートやダイアログ
    public static let sheet: CGFloat = 24
  }
}
