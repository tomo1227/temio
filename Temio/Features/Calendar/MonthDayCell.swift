import SwiftData
import SwiftUI
import TemioCore

/// 月グリッドの1日分のセル。予定・訪問のドットで状況を示す。
struct MonthDayCell: View {
  let day: Date
  let isInFocusedMonth: Bool
  let isToday: Bool
  let isSelected: Bool
  let scheduleCount: Int
  let visitCount: Int
  var moonPhase: MoonPhase?

  var body: some View {
    VStack(spacing: 2) {
      Text(day, format: .dateTime.day())
        .font(TemioTypography.caption)
        .foregroundStyle(dayForeground)

      HStack(spacing: 3) {
        if scheduleCount > 0 {
          statusDots
        }
        if visitCount > 0 {
          Circle()
            .fill(Color.accentColor)
            .frame(width: 5, height: 5)
        }
        if let moonPhase {
          Image(systemName: moonPhase.symbolName)
            .font(.system(size: 7))
            .foregroundStyle(.secondary)
        }
      }
      .frame(height: 7)
    }
    .frame(maxWidth: .infinity)
    .frame(height: 44)
    .background {
      if isToday {
        Capsule().fill(Color.accentColor.opacity(0.15))
      } else if isSelected {
        RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip)
          .fill(Color.primary.opacity(0.08))
      }
    }
    .opacity(isInFocusedMonth ? 1 : 0.3)
    .contentShape(Rectangle())
  }

  private var dayForeground: Color {
    if isToday {
      return .accentColor
    }
    if !isInFocusedMonth {
      return .secondary
    }
    return .primary
  }

  /// 予定のステータスに応じたドット（最大2つ。それ以上は件数表示に任せる）。
  @ViewBuilder
  private var statusDots: some View {
    // 件数のみを既定で示し、詳細は選択パネルに任せる。
    Circle()
      .fill(statusTint)
      .frame(width: 5, height: 5)
  }

  private var statusTint: Color {
    switch scheduleCount {
    case 0: .clear
    default: .accentColor
    }
  }
}
