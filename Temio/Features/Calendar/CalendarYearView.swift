import SwiftUI
import TemioCore

/// 年表示。12 か月のサマリーカードをグリッドで並べる簡易版。
struct CalendarYearView: View {
  @Binding var focusedDate: Date
  @Binding var mode: CalendarDisplayMode
  let buckets: CalendarDayBuckets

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
          YearMonthCard(
            month: month,
            calendar: calendar,
            scheduleCount: buckets.scheduleCount(inMonth: month),
            visitCount: buckets.visitCount(inMonth: month)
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
}
