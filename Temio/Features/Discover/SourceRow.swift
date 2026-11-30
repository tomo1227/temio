import SwiftUI
import TemioCore

/// Inbox（未整理の共有情報）の行コンポーネント。
struct SourceRow: View {
  let source: Source

  private var displayTitle: String {
    guard let title = source.title, !title.isEmpty else {
      return source.url.absoluteString
    }
    return title
  }

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
      HStack(spacing: TemioTheme.Spacing.tight) {
        Image(systemName: "link")
          .foregroundStyle(.secondary)
        Text(displayTitle)
          .font(TemioTypography.body)
          .lineLimit(2)
      }
      Text(source.url.host() ?? source.url.absoluteString)
        .font(TemioTypography.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
      if let excerpt = source.excerpt, !excerpt.isEmpty {
        Text(excerpt)
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
      Text(source.capturedAt, format: Date.FormatStyle(date: .abbreviated, time: .shortened))
        .font(TemioTypography.caption2)
        .foregroundStyle(.tertiary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
