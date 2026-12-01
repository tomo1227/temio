import TemioCore

/// SpotFilter の表示用ヘルパー。地図・カレンダーで共通利用する。
extension SpotFilter {
  /// フィルタに設定された絞り込み条件の数。バッジ表示に使う。
  var conditionCount: Int {
    var count = 0
    if !categories.isEmpty { count += 1 }
    if !timesOfDay.isEmpty { count += 1 }
    if !tagNames.isEmpty { count += 1 }
    if !scheduleStatuses.isEmpty { count += 1 }
    if dateRange != nil { count += 1 }
    return count
  }
}
