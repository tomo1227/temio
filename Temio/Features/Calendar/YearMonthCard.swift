import Foundation
import SwiftData
import SwiftUI
import TemioCore

/// 年表示（簡易版）の月カード。予定・訪問の件数を示す。
struct YearMonthCard: View {
  let month: Date
  let calendar: Calendar
  let scheduleCount: Int
  let visitCount: Int

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(month, format: .dateTime.month())
        .font(TemioTypography.heading)

      HStack(spacing: TemioTheme.Spacing.tight / 2) {
        if scheduleCount > 0 {
          Label("\(scheduleCount)", systemImage: "calendar")
            .font(TemioTypography.caption)
            .foregroundStyle(.blue)
        }
        if visitCount > 0 {
          Label("\(visitCount)", systemImage: "camera.fill")
            .font(TemioTypography.caption)
            .foregroundStyle(Color.accentColor)
        }
        if scheduleCount == 0 && visitCount == 0 {
          Text("—")
            .font(TemioTypography.caption)
            .foregroundStyle(.tertiary)
        }
        Spacer()
      }
    }
    .padding(TemioTheme.Spacing.tight)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.card)
        .fill(.quaternary.opacity(0.5))
    )
    .contentShape(Rectangle())
  }
}
