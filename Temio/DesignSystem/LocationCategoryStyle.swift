import SwiftUI
import TemioCore

/// カテゴリごとの SF Symbol とアクセントカラー。
///
/// カレンダー・地図マーカー・一覧で共通の視覚言語として使う。
public struct LocationCategoryStyle: Sendable {
  /// カテゴリに対応する SF Symbol 名。
  public let symbol: String
  /// カテゴリのアクセントカラー。
  public let tint: Color
}

extension LocationCategory {
  /// カテゴリの表示用スタイル（シンボルと色）。
  public var style: LocationCategoryStyle {
    switch self {
    case .natureLandscape: LocationCategoryStyle(symbol: "mountain.2", tint: .green)
    case .astrophotography: LocationCategoryStyle(symbol: "sparkles", tint: .indigo)
    case .flowersPlants: LocationCategoryStyle(symbol: "leaf", tint: .pink)
    case .seaWater: LocationCategoryStyle(symbol: "water.waves", tint: .cyan)
    case .architectureCityscape: LocationCategoryStyle(symbol: "building.2", tint: .orange)
    case .wildlife: LocationCategoryStyle(symbol: "pawprint", tint: .brown)
    case .other: LocationCategoryStyle(symbol: "camera.on.rectangle", tint: .gray)
    }
  }
}
