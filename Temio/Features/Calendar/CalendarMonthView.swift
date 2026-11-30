import SwiftUI
import TemioCore

/// 月グリッド表示。ナビゲーション・曜日ヘッダー・選択日の詳細パネルを含む。
struct CalendarMonthView: View {
  @Binding var focusedDate: Date
  @Binding var mode: CalendarDisplayMode
  @Binding var selectedDay: Date?
  let filter: SpotFilter
  let buckets: CalendarDayBuckets

  private var calendar: Calendar { Calendar.current }

  private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

  var body: some View {
    ScrollView {
      daysGrid
    }
    // 曜日ヘッダーはピン留めせずナビゲーションと一緒に上部に固定する。
    // Section header のピン留めだと初期スクロール位置でヘッダーがセルに重なる。
    .safeAreaInset(edge: .top) {
      VStack(spacing: 0) {
        navigation
        weekdayHeader
      }
    }
    .safeAreaInset(edge: .bottom) { selectedDayPanel }
    .animation(.default, value: selectedDay)
  }

  private var navigation: some View {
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

  private var daysGrid: some View {
    let days = monthDayGrid(for: focusedDate)
    return LazyVGrid(columns: gridColumns, spacing: 4) {
      ForEach(days, id: \.self) { day in
        if let day {
          MonthDayCell(
            day: day,
            isInFocusedMonth: calendar.isDate(day, equalTo: focusedDate, toGranularity: .month),
            isToday: calendar.isDateInToday(day),
            isSelected: selectedDay.map { calendar.isDate($0, inSameDayAs: day) } ?? false,
            scheduleCount: buckets.schedules(on: day).count,
            visitCount: buckets.visits(on: day).count,
            moonPhase: buckets.moonPhase(for: day)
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

  /// 選択日の詳細パネル。
  @ViewBuilder
  private var selectedDayPanel: some View {
    if let selectedDay {
      DayDetailPanel(day: selectedDay, filter: filter)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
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
}
