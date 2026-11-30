import SwiftUI
import TemioCore

/// 週表示。7 日分の行リストと前後移動ナビゲーションからなる。
struct CalendarWeekView: View {
  @Binding var focusedDate: Date
  @Binding var selectedDay: Date?
  let buckets: CalendarDayBuckets

  private var calendar: Calendar { Calendar.current }

  var body: some View {
    let weekInterval =
      calendar.dateInterval(of: .weekOfYear, for: focusedDate)
      ?? DateInterval(start: focusedDate, duration: 86_400 * 7)
    let days = (0..<7).compactMap {
      calendar.date(byAdding: .day, value: $0, to: weekInterval.start)
    }
    return VStack(spacing: 0) {
      navigation(for: weekInterval)
      dayRows(days)
    }
  }

  private func navigation(for weekInterval: DateInterval) -> some View {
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
  }

  private func dayRows(_ days: [Date]) -> some View {
    ScrollView {
      VStack(spacing: TemioTheme.Spacing.tight) {
        ForEach(days, id: \.self) { day in
          WeekDayRow(
            day: day,
            isToday: calendar.isDateInToday(day),
            schedules: buckets.schedules(on: day),
            visits: buckets.visits(on: day),
            moonPhase: buckets.moonPhase(for: day)
          )
          .onTapGesture { selectedDay = day }
        }
      }
      .padding(.horizontal, TemioTheme.Spacing.edge)
    }
  }
}
