import SwiftData
import SwiftUI
import TemioCore

/// カレンダーの表示モード。
enum CalendarDisplayMode: String, CaseIterable, Identifiable {
  case month, week, year, list

  var id: String { rawValue }

  var title: LocalizedStringKey {
    switch self {
    case .month: "月"
    case .week: "週"
    case .year: "年"
    case .list: "リスト"
    }
  }
}

/// 撮影予定と訪問履歴をカレンダー表示する画面（要件 §3.5）。
struct CalendarView: View {
  @Query(sort: \Schedule.startsAt) private var schedules: [Schedule]
  @Query(sort: \Visit.visitedAt) private var visits: [Visit]
  @State private var filter = SpotFilter()
  @State private var mode: CalendarDisplayMode = .month
  @State private var focusedDate = Calendar.current.startOfDay(for: .now)
  @State private var selectedDay: Date?
  @State private var isShowingFilter = false

  private var calendar: Calendar { Calendar.current }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        modePicker
        calendarContent
      }
      .navigationTitle("カレンダー")
      .toolbarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isShowingFilter = true
          } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
              .symbolVariant(filter.isEmpty ? .none : .fill)
          }
          .accessibilityLabel("フィルタ")
        }
      }
      .sheet(isPresented: $isShowingFilter) {
        SpotFilterSheet(filter: $filter)
      }
    }
    .environment(\.locale, Locale(identifier: "ja_JP"))
  }

  private var modePicker: some View {
    Picker("表示", selection: $mode) {
      ForEach(CalendarDisplayMode.allCases) { displayMode in
        Text(displayMode.title).tag(displayMode)
      }
    }
    .pickerStyle(.segmented)
    .labelsHidden()
    .padding(.horizontal, TemioTheme.Spacing.edge)
    .padding(.vertical, TemioTheme.Spacing.tight)
    .frame(maxWidth: .infinity)
    .background(.bar)
  }

  @ContentBuilder
  private var calendarContent: some View {
    switch mode {
    case .month:
      CalendarMonthView(
        focusedDate: $focusedDate,
        selectedDay: $selectedDay,
        filter: filter,
        buckets: dayBuckets()
      )
    case .week:
      CalendarWeekView(
        focusedDate: $focusedDate,
        selectedDay: $selectedDay,
        buckets: dayBuckets()
      )
    case .year:
      CalendarYearView(
        focusedDate: $focusedDate,
        buckets: dayBuckets()
      ) { month in
        if let selectedDay, !calendar.isDate(selectedDay, equalTo: month, toGranularity: .month) {
          self.selectedDay = nil
        }
        focusedDate = month
        mode = .month
      }
    case .list:
      CalendarListView(buckets: dayBuckets())
    }
  }

  // MARK: - データ

  /// 各表示モードの描画構築につき 1 度だけ生成する日別集計。
  private func dayBuckets() -> CalendarDayBuckets {
    CalendarDayBuckets(schedules: schedules, visits: visits, filter: filter, calendar: calendar)
  }
}

/// カレンダー描画用に撮影予定・訪問を日別（月別）に事前集計するヘルパー。
/// 各表示モードのサブビュー（CalendarMonthView など）に渡す。
///
/// 各表示モードの描画構築で 1 度だけ構築し、セルごとの全件フィルタリングと
/// セルごとの LunarCalculator 生成を避ける。
@MainActor
struct CalendarDayBuckets {
  /// フィルタ適用後の全撮影予定（元の順序を維持）。
  let visibleSchedules: [Schedule]
  /// フィルタ適用後の全訪問（元の順序を維持）。
  let visibleVisits: [Visit]

  private let calendar: Calendar
  private let lunarCalculator: LunarCalculator
  private var scheduleBuckets: [Date: [Schedule]]
  private var visitBuckets: [Date: [Visit]]

  init(schedules: [Schedule], visits: [Visit], filter: SpotFilter, calendar: Calendar) {
    self.calendar = calendar
    self.lunarCalculator = LunarCalculator(location: NaturalInfoModel.defaultLocation)
    let visibleSchedules = schedules.filter { Self.isVisible($0, filter: filter) }
    let visibleVisits = visits.filter { filter.matches($0.location) }
    self.visibleSchedules = visibleSchedules
    self.visibleVisits = visibleVisits

    var scheduleBuckets: [Date: [Schedule]] = [:]
    for schedule in visibleSchedules {
      for day in Self.overlapDays(of: schedule, calendar: calendar) {
        scheduleBuckets[day, default: []].append(schedule)
      }
    }
    self.scheduleBuckets = scheduleBuckets

    var visitBuckets: [Date: [Visit]] = [:]
    for visit in visibleVisits {
      visitBuckets[calendar.startOfDay(for: visit.visitedAt), default: []].append(visit)
    }
    self.visitBuckets = visitBuckets
  }

  /// 指定日に重なる撮影予定。
  func schedules(on day: Date) -> [Schedule] {
    scheduleBuckets[calendar.startOfDay(for: day)] ?? []
  }

  /// 指定日の訪問。
  func visits(on day: Date) -> [Visit] {
    visitBuckets[calendar.startOfDay(for: day)] ?? []
  }

  /// 軽量な月相計算（rise/set を伴わない）でセル用の月相を得る。
  func moonPhase(for day: Date) -> MoonPhase {
    lunarCalculator.phase(at: calendar.startOfDay(for: day).timeIntervalSince1970)
  }

  /// 何かしらの予定・訪問がある日（予定の開始日基準）。
  var daysWithContent: [Date] {
    var set = Set<Date>()
    for schedule in visibleSchedules {
      set.insert(calendar.startOfDay(for: schedule.startsAt))
    }
    for visit in visibleVisits {
      set.insert(calendar.startOfDay(for: visit.visitedAt))
    }
    return set.sorted()
  }

  func scheduleCount(inMonth month: Date) -> Int {
    guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return 0 }
    let start = monthInterval.start
    let end = monthInterval.end
    return visibleSchedules.filter { $0.startsAt < end && $0.endsAt > start }.count
  }

  func visitCount(inMonth month: Date) -> Int {
    guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return 0 }
    let start = monthInterval.start
    let end = monthInterval.end
    return visibleVisits.filter { $0.visitedAt >= start && $0.visitedAt < end }.count
  }

  /// 表示対象の撮影予定か（スポットの時間帯、完了表示オプション、ステータス条件を適用）。
  private static func isVisible(_ schedule: Schedule, filter: SpotFilter) -> Bool {
    guard filter.matchesTimeOfDay(of: schedule.location) else { return false }
    guard !filter.hidesCompletedSchedules || schedule.status != .completed else {
      return false
    }
    if !filter.scheduleStatuses.isEmpty && !filter.scheduleStatuses.contains(schedule.status) {
      return false
    }
    return true
  }

  /// schedule が重なる各日（その日の startOfDay）を列挙する。
  private static func overlapDays(of schedule: Schedule, calendar: Calendar) -> [Date] {
    var days: [Date] = []
    var day = calendar.startOfDay(for: schedule.startsAt)
    // 異常データ（極端に長い予定）でも無限ループしないよう上限を設ける。
    for _ in 0..<3_660 {
      guard day < schedule.endsAt else { break }
      if let interval = calendar.dateInterval(of: .day, for: day),
        schedule.startsAt < interval.end && schedule.endsAt > interval.start
      {
        days.append(day)
      }
      guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
      day = next
    }
    return days
  }
}
