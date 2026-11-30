import SwiftUI
import TemioCore

/// リスト表示。予定・訪問のある日を日付セクションで並べる。
struct CalendarListView: View {
  let buckets: CalendarDayBuckets

  var body: some View {
    let contentDays = buckets.daysWithContent
    return List {
      ForEach(contentDays, id: \.self) { day in
        Section {
          ForEach(buckets.schedules(on: day)) { schedule in
            ScheduleRow(schedule: schedule)
          }
          ForEach(buckets.visits(on: day)) { visit in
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
      if contentDays.isEmpty {
        ContentUnavailableView(
          "予定がありません",
          systemImage: "calendar",
          description: Text("撮影予定や訪問履歴がまだありません")
        )
      }
    }
  }
}
