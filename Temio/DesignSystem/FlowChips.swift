import SwiftUI

/// 複数の選択チップを折り返して並べるレイアウト。
struct FlowChips<Content: View>: View {
  @ViewBuilder let content: Content

  var body: some View {
    FlowLayout(spacing: TemioTheme.Spacing.tight / 2) {
      content
    }
  }
}

/// シンプルな折り返しレイアウト。SwiftUI の Layout プロトコルで実装する。
///
/// 全チップを「最も幅の広いチップ」と同じ幅で配置する。チップごとにラベル長が異なると
/// ボタンの大きさが不揃いに見えるため、折り返しが発生しても大きさが揃うようにしている。
/// 最も幅の広いチップが行幅を超える場合は行幅に丸め、ラベルを折り返させる。
/// 高さも同様に、行ごとに「最も高いチップ」の高さを行全体に提案することで揃えている。
private struct FlowLayout: Layout {
  var spacing: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let rows = makeRows(of: subviews, availableWidth: proposal.width ?? .infinity)
    let height = rows.reduce(into: 0) { total, row in
      if total > 0 { total += spacing }
      total += row.height
    }
    let width = rows.map(\.width).max() ?? 0
    return CGSize(width: proposal.width ?? width, height: height)
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    let rows = makeRows(of: subviews, availableWidth: bounds.width)
    var y = bounds.minY
    for row in rows {
      var x = bounds.minX
      for index in row.indices {
        subviews[index].place(
          at: CGPoint(x: x, y: y),
          proposal: ProposedViewSize(width: row.chipWidth, height: row.height)
        )
        x += row.chipWidth + spacing
      }
      y += row.height + spacing
    }
  }

  /// 全チップをそろえる幅。最も幅の広いチップの理想幅を行幅に収まる範囲で丸めたもの。
  private func uniformChipWidth(of subviews: Subviews, availableWidth: CGFloat) -> CGFloat {
    guard let widest = subviews.map({ $0.sizeThatFits(.unspecified).width }).max() else {
      return 0
    }
    return min(widest, availableWidth)
  }

  /// チップを測って行に分け、各行の幅と高さ（行内で最も高いチップの高さ）を返す。
  private func makeRows(of subviews: Subviews, availableWidth: CGFloat) -> [Row] {
    let chipWidth = uniformChipWidth(of: subviews, availableWidth: availableWidth)
    var rows: [Row] = []
    var current: Row?

    for (index, subview) in subviews.enumerated() {
      let height = subview.sizeThatFits(ProposedViewSize(width: chipWidth, height: nil)).height
      if var row = current, row.width + spacing + chipWidth > availableWidth {
        rows.append(row)
        current = nil
      }
      if current == nil {
        current = Row(chipWidth: chipWidth, indices: [])
      }
      current!.indices.append(index)
      current!.width += (current!.indices.count > 1 ? spacing : 0) + chipWidth
      current!.height = max(current!.height, height)
    }
    if let row = current {
      rows.append(row)
    }
    // すべての行を最大行高に揃える。行ごとに高さが変わるのを防ぐ。
    let rowHeight = rows.map(\.height).max() ?? 0
    for index in rows.indices {
      rows[index].height = rowHeight
    }
    return rows
  }

  /// 1 行分のチップの配置情報。行内の全チップに共通の幅と高さを持つ。
  private struct Row {
    var chipWidth: CGFloat
    var indices: [Int]
    var width: CGFloat = 0
    var height: CGFloat = 0
  }
}
