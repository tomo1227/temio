import Foundation
import SwiftData

/// 地図・カレンダー・Discover・Journal で共通して使うスポット抽出条件（要件 §3.7/§3.9）。
///
/// どの画面からも同じ意味で解釈される単純な値型として表現し、
/// 画面固有の解釈（地図はマーカー、カレンダーは日付セルなど）は受け手側で行う。
public struct SpotFilter: Equatable, Sendable {
  /// 選択されたカテゴリ。空配列は全カテゴリを意味する。
  public var categories: Set<LocationCategory>

  /// スポットに登録された時間帯。空集合は指定なし。
  public var timesOfDay: Set<SpotTimeOfDay>

  /// 選択されたタグ名。
  public var tagNames: Set<String>

  /// タグの結合方法。
  public var tagMatch: TagMatchMode

  /// 対象とする撮影予定のステータス。空配列は全ステータスを意味する。
  public var scheduleStatuses: Set<ScheduleStatus>

  /// 完了した撮影予定を結果から除外するか（要件 §3.7）。
  public var hidesCompletedSchedules: Bool

  /// 対象期間。nil は期間指定なし。
  public var dateRange: DateRange?

  public init(
    categories: Set<LocationCategory> = [],
    timesOfDay: Set<SpotTimeOfDay> = [],
    tagNames: Set<String> = [],
    tagMatch: TagMatchMode = .any,
    scheduleStatuses: Set<ScheduleStatus> = [],
    hidesCompletedSchedules: Bool = true,
    dateRange: DateRange? = nil
  ) {
    self.categories = categories
    self.timesOfDay = timesOfDay
    self.tagNames = tagNames
    self.tagMatch = tagMatch
    self.scheduleStatuses = scheduleStatuses
    self.hidesCompletedSchedules = hidesCompletedSchedules
    self.dateRange = dateRange
  }

  /// フィルタが何も条件を絞り込んでいないか。
  ///
  /// `hidesCompletedSchedules` は表示オプションであり、スポット自体の絞り込み条件ではないため対象外。
  public var isEmpty: Bool {
    categories.isEmpty && timesOfDay.isEmpty && tagNames.isEmpty && scheduleStatuses.isEmpty
      && dateRange == nil
  }

  /// 条件を満たすスポットだけを残す。
  public func apply(to locations: [Location]) -> [Location] {
    locations.filter(matches)
  }

  /// スポットが条件に合致するか。
  ///
  /// スポット自体の属性（カテゴリ・時間帯・タグ）と、期間指定がある場合は
  /// 訪問履歴・表示対象の撮影予定の存在を判定する。
  /// `hidesCompletedSchedules` はスポットの存否ではなく撮影予定の表示に影響する。
  public func matches(_ location: Location) -> Bool {
    if !categories.isEmpty && !categories.contains(location.category) {
      return false
    }
    guard matchesTimeOfDay(of: location) else { return false }

    if !tagNames.isEmpty {
      let names = Set(location.tags.map(\.name))
      let matchedCount = tagNames.intersection(names).count
      switch tagMatch {
      case .any where matchedCount == 0:
        return false
      case .all where matchedCount != tagNames.count:
        return false
      default:
        break
      }
    }

    if let dateRange {
      let hasVisitInRange = location.visits.contains { dateRange.contains($0.visitedAt) }
      let hasScheduleInRange = location.schedules.contains { schedule in
        if !scheduleStatuses.isEmpty && !scheduleStatuses.contains(schedule.status) {
          return false
        }
        return dateRange.overlaps(schedule.startsAt...schedule.endsAt)
      }
      if !hasVisitInRange && !hasScheduleInRange {
        return false
      }
    }

    return true
  }

  /// スポットの時間帯が選択済みのいずれかに一致するか。指定なしなら未設定のスポットも含む。
  public func matchesTimeOfDay(of location: Location) -> Bool {
    if timesOfDay.isEmpty { return true }
    guard let timeOfDay = location.timeOfDay else { return false }
    return timesOfDay.contains(timeOfDay)
  }

  /// スポットに紐づく撮影予定のうち、このフィルタで表示すべきもの。
  public func visibleSchedules(of location: Location) -> [Schedule] {
    visibleSchedules(of: location, in: dateRange)
  }

  /// 特定の日で表示すべき撮影予定。日またぎの予定も含む（要件 §3.9）。
  public func visibleSchedules(of location: Location, on day: Date, calendar: Calendar = .current)
    -> [Schedule]
  {
    guard let dayInterval = calendar.dateInterval(of: .day, for: day) else { return [] }
    return visibleSchedules(of: location, in: nil).filter { schedule in
      schedule.startsAt < dayInterval.end && schedule.endsAt > dayInterval.start
    }
  }

  private func visibleSchedules(of location: Location, in dateRange: DateRange?) -> [Schedule] {
    guard matchesTimeOfDay(of: location) else { return [] }
    return location.schedules.filter { schedule in
      guard !hidesCompletedSchedules || schedule.status != .completed else { return false }
      if !scheduleStatuses.isEmpty && !scheduleStatuses.contains(schedule.status) {
        return false
      }
      if let dateRange, !dateRange.overlaps(schedule.startsAt...schedule.endsAt) {
        return false
      }
      return true
    }
  }

  /// タグ複数選択時の結合方法。
  public enum TagMatchMode: String, CaseIterable, Sendable {
    /// いずれか 1 つでも含んでいれば一致（OR）。
    case any
    /// すべて含んでいなければ一致しない（AND）。
    case all
  }

  /// 年または期間による絞り込み。
  public enum DateRange: Equatable, Sendable {
    /// 暦年で絞り込む。
    case year(Int)
    /// 境界を含む期間で絞り込む。開始 > 終了の場合は何も含まない。
    case between(start: Date, end: Date)

    /// 指定した瞬間が範囲内か。
    func contains(_ date: Date) -> Bool {
      switch self {
      case .year(let year):
        Calendar.current.component(.year, from: date) == year
      case .between(let start, let end):
        (start...end).contains(date)
      }
    }

    /// 指定した閉区間がこの範囲と重なるか。
    func overlaps(_ interval: ClosedRange<Date>) -> Bool {
      switch self {
      case .year(let year):
        guard let bounds = calendarYearInterval(year) else { return false }
        return bounds.overlaps(interval)
      case .between(let start, let end):
        return (start...end).overlaps(interval)
      }
    }

    private func calendarYearInterval(_ year: Int) -> Range<Date>? {
      let startOfYear = Calendar.current.date(from: DateComponents(year: year, month: 1, day: 1))
      let endOfYear = Calendar.current.date(from: DateComponents(year: year + 1, month: 1, day: 1))
      guard let startOfYear, let endOfYear else { return nil }
      return startOfYear..<endOfYear
    }
  }
}
