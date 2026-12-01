import SwiftUI
import TemioCore

/// 年表示。12 か月のサマリーカードをグリッドで並べる簡易版。
struct CalendarYearView: View {
  @Binding var focusedDate: Date
  let buckets: CalendarDayBuckets
  let selectMonth: (Date) -> Void

  private var calendar: Calendar { Calendar.current }

  var body: some View {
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
          Button {
            selectMonth(month)
          } label: {
            YearMonthCard(
              month: month,
              calendar: calendar,
              scheduleCount: buckets.scheduleCount(inMonth: month),
              visitCount: buckets.visitCount(inMonth: month)
            )
          }
          .buttonStyle(.plain)
          .accessibilityIdentifier("calendar-year-month-\(calendar.component(.month, from: month))")
        }
      }
      .padding(TemioTheme.Spacing.edge)
    }
    .safeAreaInset(edge: .top, spacing: 0) {
      yearNavigation
    }
  }

  private var yearNavigation: some View {
    HStack {
      Button("前年", systemImage: "chevron.left") {
        moveYear(by: -1)
      }
      .labelStyle(.iconOnly)
      Spacer()
      Text(focusedDate, format: .dateTime.year())
        .font(TemioTypography.heading)
      Spacer()
      Button("翌年", systemImage: "chevron.right") {
        moveYear(by: 1)
      }
      .labelStyle(.iconOnly)
    }
    .padding(.horizontal, TemioTheme.Spacing.edge)
    .padding(.vertical, TemioTheme.Spacing.tight)
    .background(.bar)
  }

  private func moveYear(by offset: Int) {
    if let date = calendar.date(byAdding: .year, value: offset, to: focusedDate) {
      focusedDate = date
    }
  }
}
