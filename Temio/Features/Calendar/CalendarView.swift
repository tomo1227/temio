import SwiftData
import SwiftUI
import TemioCore

/// カレンダーの表示モード。
enum CalendarDisplayMode: String, CaseIterable, Identifiable {
  case month, week, year, list

  var id: String { rawValue }

  var title: String {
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
      Group {
        switch mode {
        case .month: monthGrid
        case .week: weekStrip
        case .year: yearGrid
        case .list: dayList
        }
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
        CalendarFilterSheet(filter: $filter)
      }
    }
  }

  // MARK: - 月表示

  private var monthGrid: some View {
    ScrollView {
      monthDays
    }
    // 曜日ヘッダーはピン留めせずナビゲーションと一緒に上部に固定する。
    // Section header のピン留めだと初期スクロール位置でヘッダーがセルに重なる。
    .safeAreaInset(edge: .top) {
      VStack(spacing: 0) {
        monthNavigation
        weekdayHeader
      }
    }
    .safeAreaInset(edge: .bottom) { selectedDayPanel }
    .animation(.default, value: selectedDay)
  }

  private var monthNavigation: some View {
    VStack(spacing: TemioTheme.Spacing.tight / 2) {
      HStack {
        Button {
          focusedDate =
            calendar.date(byAdding: .month, value: -1, to: focusedDate)
            ?? focusedDate
        } label: {
          Image(systemName: "chevron.left")
        }
        .accessibilityLabel("前の月")

        Spacer()

        Picker("表示", selection: $mode) {
          ForEach(CalendarDisplayMode.allCases) { displayMode in
            Text(displayMode.title).tag(displayMode)
          }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()

        Spacer()

        Button {
          focusedDate =
            calendar.date(byAdding: .month, value: 1, to: focusedDate)
            ?? focusedDate
        } label: {
          Image(systemName: "chevron.right")
        }
        .accessibilityLabel("次の月")
      }
      Text(focusedDate, format: .dateTime.year().month())
        .font(TemioTypography.heading)
    }
    .padding(.horizontal, TemioTheme.Spacing.edge)
    .padding(.vertical, TemioTheme.Spacing.tight)
    .background(.bar)
  }

  /// 曜日ヘッダー。スクロールに追従せず常時表示する。
  private var weekdayHeader: some View {
    let symbols = calendar.shortWeekdaySymbols
    return HStack(spacing: 0) {
      ForEach(0..<7, id: \.self) { offset in
        let index = (calendar.firstWeekday - 1 + offset) % symbols.count
        Text(symbols[index])
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
          .frame(maxWidth: .infinity)
      }
    }
    .padding(.horizontal, TemioTheme.Spacing.tight)
    .padding(.vertical, 4)
    .background(.bar)
  }

  private var monthDays: some View {
    let days = monthDayGrid(for: focusedDate)
    return LazyVGrid(columns: gridColumns, spacing: 4) {
      ForEach(days, id: \.self) { day in
        if let day {
          MonthDayCell(
            day: day,
            isInFocusedMonth: calendar.isDate(day, equalTo: focusedDate, toGranularity: .month),
            isToday: calendar.isDateInToday(day),
            isSelected: selectedDay.map { calendar.isDate($0, inSameDayAs: day) } ?? false,
            scheduleCount: visibleSchedules(on: day).count,
            visitCount: visibleVisits(on: day).count,
            moonPhase: moonPhase(for: day)
          )
          .onTapGesture { selectedDay = day }
        } else {
          Color.clear
            .aspectRatio(1, contentMode: .fit)
        }
      }
    }
    .padding(.horizontal, TemioTheme.Spacing.tight)
  }

  /// 軽量な月相計算（rise/set を伴わない）でセル用の月相を得る。
  private func moonPhase(for day: Date) -> MoonPhase? {
    let dayStart = calendar.startOfDay(for: day)
    let lunar = LunarCalculator(location: NaturalInfoModel.defaultLocation)
    return lunar.phase(at: dayStart.timeIntervalSince1970)
  }

  private var gridColumns: [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
  }

  /// 選択日の詳細パネル。
  @ViewBuilder
  private var selectedDayPanel: some View {
    if let selectedDay {
      DayDetailPanel(day: selectedDay, filter: filter)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
  }

  // MARK: - 週表示

  private var weekStrip: some View {
    let weekInterval =
      calendar.dateInterval(of: .weekOfYear, for: focusedDate)
      ?? DateInterval(start: focusedDate, duration: 86_400 * 7)
    let days = (0..<7).compactMap {
      calendar.date(byAdding: .day, value: $0, to: weekInterval.start)
    }
    return VStack(spacing: 0) {
      HStack {
        Button {
          focusedDate =
            calendar.date(byAdding: .weekOfYear, value: -1, to: focusedDate)
            ?? focusedDate
        } label: {
          Image(systemName: "chevron.left")
        }
        .accessibilityLabel("前の週")
        Spacer()
        Text(weekInterval.start, format: .dateTime.month().day())
          .font(TemioTypography.heading)
        Text(" – ")
        Text(weekInterval.end.addingTimeInterval(-1), format: .dateTime.month().day())
          .font(TemioTypography.heading)
        Spacer()
        Button {
          focusedDate =
            calendar.date(byAdding: .weekOfYear, value: 1, to: focusedDate)
            ?? focusedDate
        } label: {
          Image(systemName: "chevron.right")
        }
        .accessibilityLabel("次の週")
      }
      .padding(.horizontal, TemioTheme.Spacing.edge)
      .padding(.vertical, TemioTheme.Spacing.tight)

      ScrollView {
        VStack(spacing: TemioTheme.Spacing.tight) {
          ForEach(days, id: \.self) { day in
            WeekDayRow(
              day: day,
              isToday: calendar.isDateInToday(day),
              schedules: visibleSchedules(on: day),
              visits: visibleVisits(on: day),
              moonPhase: moonPhase(for: day)
            )
            .onTapGesture { selectedDay = day }
          }
        }
        .padding(.horizontal, TemioTheme.Spacing.edge)
      }
    }
  }

  // MARK: - 年表示（簡易版）

  private var yearGrid: some View {
    let year = calendar.component(.year, from: focusedDate)
    let months = (1...12).compactMap {
      calendar.date(from: DateComponents(year: year, month: $0, day: 1))
    }
    return ScrollView {
      LazyVGrid(
        columns: [GridItem(.flexible()), GridItem(.flexible())],
        spacing: TemioTheme.Spacing.standard
      ) {
        ForEach(months, id: \.self) { month in
          YearMonthCard(
            month: month,
            calendar: calendar,
            scheduleCount: schedulesInMonth(month, schedules: visibleSchedulesInRange),
            visitCount: visitsInMonth(month, visits: visibleVisitsInRange)
          )
          .onTapGesture {
            focusedDate = month
            mode = .month
          }
        }
      }
      .padding(TemioTheme.Spacing.edge)
    }
  }

  // MARK: - リスト表示

  private var dayList: some View {
    List {
      ForEach(daysWithContent, id: \.self) { day in
        Section {
          ForEach(visibleSchedules(on: day)) { schedule in
            ScheduleRow(schedule: schedule)
          }
          ForEach(visibleVisits(on: day)) { visit in
            VisitRow(visit: visit)
          }
        } header: {
          Text(day, format: .dateTime.year().month().day().weekday())
        }
      }
    }
    #if os(iOS)
      .listStyle(.insetGrouped)
    #endif
    .overlay {
      if daysWithContent.isEmpty {
        ContentUnavailableView(
          "予定がありません",
          systemImage: "calendar",
          description: Text("撮影予定や訪問履歴がまだありません")
        )
      }
    }
  }

  /// 何かしらの予定・訪問がある日。
  private var daysWithContent: [Date] {
    var set = Set<Date>()
    for schedule in visibleSchedulesInRange {
      set.insert(calendar.startOfDay(for: schedule.startsAt))
    }
    for visit in visibleVisitsInRange {
      set.insert(calendar.startOfDay(for: visit.visitedAt))
    }
    return set.sorted()
  }

  // MARK: - データ

  /// 表示対象の撮影予定（完了表示オプションとステータス・期間条件を適用）。
  private var visibleSchedulesInRange: [Schedule] {
    schedules.filter { schedule in
      guard !filter.hidesCompletedSchedules || schedule.status != .completed else {
        return false
      }
      if !filter.scheduleStatuses.isEmpty && !filter.scheduleStatuses.contains(schedule.status) {
        return false
      }
      return true
    }
  }

  private var visibleVisitsInRange: [Visit] {
    visits.filter { matchesFilter(visit: $0) }
  }

  private func visibleSchedules(on day: Date) -> [Schedule] {
    guard let dayInterval = calendar.dateInterval(of: .day, for: day) else { return [] }
    return visibleSchedulesInRange.filter { schedule in
      schedule.startsAt < dayInterval.end && schedule.endsAt > dayInterval.start
    }
  }

  private func visibleVisits(on day: Date) -> [Visit] {
    visibleVisitsInRange.filter { calendar.isDate($0.visitedAt, inSameDayAs: day) }
  }

  /// 訪問はスポットのカテゴリ・タグ条件のみを判定する（日付は日単位で扱う）。
  private func matchesFilter(visit: Visit) -> Bool {
    return filter.matches(visit.location)
  }

  private func monthDayGrid(for date: Date) -> [Date?] {
    guard let monthInterval = calendar.dateInterval(of: .month, for: date) else {
      return [date]
    }
    let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
    let offset = (firstWeekday - calendar.firstWeekday + 7) % 7
    let dayCount = calendar.range(of: .day, in: .month, for: date)?.count ?? 30
    var grid: [Date?] = Array(repeating: nil, count: offset)
    for dayIndex in 0..<dayCount {
      grid.append(calendar.date(byAdding: .day, value: dayIndex, to: monthInterval.start))
    }
    while grid.count % 7 != 0 {
      grid.append(nil)
    }
    return grid
  }

  private func schedulesInMonth(_ month: Date, schedules: [Schedule]) -> Int {
    guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return 0 }
    return schedules.filter { $0.startsAt < monthInterval.end && $0.endsAt > monthInterval.start }
      .count
  }

  private func visitsInMonth(_ month: Date, visits: [Visit]) -> Int {
    guard let monthInterval = calendar.dateInterval(of: .month, for: month) else { return 0 }
    return visits.filter { $0.visitedAt >= monthInterval.start && $0.visitedAt < monthInterval.end }
      .count
  }
}
