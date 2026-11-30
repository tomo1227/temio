import SwiftData
import SwiftUI
import TemioCore

/// 週表示・リスト表示で使う1日分の行。
struct WeekDayRow: View {
  let day: Date
  let isToday: Bool
  let schedules: [Schedule]
  let visits: [Visit]
  var moonPhase: MoonPhase?

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      HStack(spacing: TemioTheme.Spacing.tight / 2) {
        Text(day, format: .dateTime.month().day().weekday())
          .font(TemioTypography.caption.weight(.bold))
        if isToday {
          Text("今日")
            .font(TemioTypography.caption)
            .padding(.horizontal, TemioTheme.Spacing.tight / 2)
            .padding(.vertical, 1)
            .background(Capsule().fill(Color.accentColor.opacity(0.2)))
            .foregroundStyle(Color.accentColor)
        }
        if let moonPhase {
          Image(systemName: moonPhase.symbolName)
            .font(TemioTypography.caption2)
            .foregroundStyle(.secondary)
            .accessibilityLabel("月相: \(moonPhase.japaneseName)")
        }
        Spacer()
      }

      if schedules.isEmpty && visits.isEmpty {
        Text("予定・訪問なし")
          .font(TemioTypography.caption)
          .foregroundStyle(.tertiary)
      }

      ForEach(schedules) { schedule in
        scheduleLine(schedule)
      }
      ForEach(visits) { visit in
        visitLine(visit)
      }
    }
    .padding(TemioTheme.Spacing.tight)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip)
        .fill(.quaternary.opacity(0.5))
    )
    .contentShape(Rectangle())
  }

  private func scheduleLine(_ schedule: Schedule) -> some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      Circle()
        .fill(statusTint(schedule.status))
        .frame(width: 6, height: 6)
      Text(schedule.location.name)
        .font(TemioTypography.caption)
        .lineLimit(1)
      Spacer()
      Text(schedule.startsAt, format: .dateTime.hour().minute())
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
    }
  }

  private func visitLine(_ visit: Visit) -> some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      Circle()
        .fill(Color.accentColor)
        .frame(width: 6, height: 6)
      Text(visit.location.name)
        .font(TemioTypography.caption)
        .lineLimit(1)
      Spacer()
      Image(systemName: "camera.fill")
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
    }
  }

  private func statusTint(_ status: ScheduleStatus) -> Color {
    switch status {
    case .wantToGo: .pink
    case .planned: .blue
    case .completed: .green
    case .canceled: .secondary
    }
  }
}
