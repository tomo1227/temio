import SwiftUI
import TemioCore

/// 潮汐情報。実データ接続前は空スロットとして出典と未接続状態を明示する。
struct TideInfoView: View {
  let info: NaturalInfo

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      NaturalInfoSectionHeader(title: "潮汐", systemImage: "water.waves", badge: .prediction)

      NaturalInfoRow(label: "満潮・干潮", value: "未接続")
      Text(MsilTideService.attribution)
        .font(TemioTypography.caption2)
        .foregroundStyle(.tertiary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}
