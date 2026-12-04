import SwiftUI
import TemioCore

/// 月グリッド表示。ナビゲーション・曜日ヘッダー・選択日の詳細パネルを含む。
struct CalendarMonthView: View {
  @Binding var focusedDate: Date
  @Binding var selectedDay: Date?
  let filter: SpotFilter
  let buckets: CalendarDayBuckets

  @State private var isChoosingMonth = false
  @State private var chosenYear = 1
  @State private var chosenMonth = 1
  @State private var yearRange = 1...1
  @State private var invalidMonth = false

  private var calendar: Calendar {
    var calendar = Calendar.current
    let firstWeekday = calendar.firstWeekday
    calendar.locale = Locale(identifier: "ja_JP")
    calendar.firstWeekday = firstWeekday
    return calendar
  }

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
    .sheet(isPresented: $isChoosingMonth) {
      monthPicker
    }
  }

  private var navigation: some View {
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
      Button {
        isChoosingMonth = true
      } label: {
        HStack(spacing: TemioTheme.Spacing.tight / 2) {
          Text(focusedDate, format: .dateTime.year().month())
            .font(TemioTypography.heading)
          Image(systemName: "chevron.down")
            .font(TemioTypography.caption)
        }
      }
      .accessibilityLabel("年月を選ぶ")
      .accessibilityValue(Text(focusedDate, format: .dateTime.year().month()))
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
    .padding(.horizontal, TemioTheme.Spacing.edge)
    .padding(.vertical, TemioTheme.Spacing.tight)
    .background(.bar)
  }

  private var monthPicker: some View {
    NavigationStack {
      HStack(spacing: 0) {
        Picker("年", selection: $chosenYear) {
          ForEach(yearRange, id: \.self) { year in
            Text(String(year)).tag(year)
          }
        }
        Picker("月", selection: $chosenMonth) {
          ForEach(1...calendar.monthSymbols.count, id: \.self) { month in
            Text(calendar.monthSymbols[month - 1]).tag(month)
          }
        }
      }
      #if os(iOS)
        .pickerStyle(.wheel)
      #endif
      .navigationTitle("年月を選ぶ")
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("キャンセル", role: .cancel) { isChoosingMonth = false }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("完了") {
            var components = calendar.dateComponents([.era, .year, .month], from: focusedDate)
            components.year = chosenYear
            components.month = chosenMonth
            components.day = 1
            if let date = calendar.date(from: components) {
              focusedDate = date
              if let selectedDay,
                !calendar.isDate(selectedDay, equalTo: date, toGranularity: .month)
              {
                self.selectedDay = nil
              }
              isChoosingMonth = false
            } else {
              invalidMonth = true
            }
          }
        }
      }
    }
    .presentationDetents([.medium, .large])
    .alert("選択した年月を表示できません", isPresented: $invalidMonth) {
      Button("OK", role: .cancel) {}
    }
    .onAppear {
      chosenYear = calendar.component(.year, from: focusedDate)
      chosenMonth = calendar.component(.month, from: focusedDate)
      yearRange = max(1, chosenYear - 100)...(chosenYear + 100)
    }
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
