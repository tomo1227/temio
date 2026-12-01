import SwiftUI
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

extension SpotTimeOfDay {
  var displayName: LocalizedStringKey {
    switch self {
    case .earlyMorning: "早朝"
    case .morning: "朝"
    case .daytime: "昼"
    case .evening: "夕方"
    case .night: "夜"
    case .lateNight: "深夜"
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

  /// ステータスを表すアクセント色。行・チップ・シートで共通。
  public var tint: Color {
    switch self {
    case .wantToGo: .pink
    case .planned: .blue
    case .completed: .green
    case .canceled: .secondary
    }
  }
}
