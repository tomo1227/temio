import Foundation
import TemioCore

/// カテゴリの日本語表示名。
extension LocationCategory {
  public var displayName: String {
    switch self {
    case .natureLandscape: "自然・風景"
    case .astrophotography: "天体・星景"
    case .flowersPlants: "花・植物"
    case .seaWater: "海・水辺"
    case .architectureCityscape: "建築・街並み"
    case .wildlife: "野生動物"
    case .other: "その他"
    }
  }
}

/// 撮影予定ステータスの日本語表示名。
extension ScheduleStatus {
  public var displayName: String {
    switch self {
    case .wantToGo: "行きたい"
    case .planned: "予定"
    case .completed: "完了"
    case .canceled: "キャンセル"
    }
  }
}
