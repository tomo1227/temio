import SwiftUI
import TemioCore

/// 撮影予定のコンパクトな行表示。ステータスチップと期間を示す。
struct ScheduleRow: View {
  let schedule: Schedule

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(schedule.status.displayName)
          .font(TemioTypography.caption)
          .padding(.horizontal, TemioTheme.Spacing.tight)
          .padding(.vertical, 2)
          .background(Capsule().fill(statusTint.opacity(0.18)))
          .foregroundStyle(statusTint)
        Spacer()
      }
      periodText
        .font(TemioTypography.body)
      if let memo = schedule.memo, !memo.isEmpty {
        Text(memo)
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      }
    }
  }

  private var statusTint: Color {
    switch schedule.status {
    case .wantToGo: .pink
    case .planned: .blue
    case .completed: .green
    case .canceled: .secondary
    }
  }

  private var periodText: some View {
    let start = Text(schedule.startsAt, format: .dateTime.year().month().day().hour().minute())
    let endFormat: Date.FormatStyle =
      Calendar.current.isDate(schedule.startsAt, inSameDayAs: schedule.endsAt)
      ? .dateTime.hour().minute()
      : .dateTime.year().month().day().hour().minute()
    return Text("\(start) – \(Text(schedule.endsAt, format: endFormat))")
  }
}
