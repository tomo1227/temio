import SwiftData
import SwiftUI
import TemioCore

/// スポットの詳細表示。訪問履歴と撮影予定を時系列で並べる。
struct LocationDetailView: View {
  @Bindable var location: Location
  @Environment(\.modelContext) private var modelContext
  @State private var isEditing = false

  var body: some View {
    List {
      Section {
        VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
          HStack {
            Image(systemName: location.category.style.symbol)
              .foregroundStyle(location.category.style.tint)
            Text(location.category.rawValue)
          }
          .font(TemioTypography.caption)
          if let address = location.address, !address.isEmpty {
            Text(address)
              .font(TemioTypography.body)
          }
          if !location.tags.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
              HStack(spacing: TemioTheme.Spacing.tight / 2) {
                ForEach(location.tags) { tag in
                  Text(tag.name)
                    .font(TemioTypography.caption)
                    .padding(.horizontal, TemioTheme.Spacing.tight)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.quaternary))
                }
              }
            }
          }
        }
        .padding(.vertical, TemioTheme.Spacing.tight / 2)
      }
      if let memo = location.memo, !memo.isEmpty {
        Section("メモ") {
          Text(memo)
            .font(TemioTypography.body)
        }
      }
      Section("訪問履歴") {
        if location.visits.isEmpty {
          Text("まだ訪問記録がありません")
            .foregroundStyle(.secondary)
        } else {
          ForEach(location.visits.sorted(by: { $0.visitedAt > $1.visitedAt })) { visit in
            VStack(alignment: .leading, spacing: 4) {
              Text(visit.visitedAt, format: .dateTime.year().month().day())
                .font(TemioTypography.caption)
              if let memo = visit.memo, !memo.isEmpty {
                Text(memo)
                  .font(TemioTypography.body)
                  .foregroundStyle(.secondary)
              }
            }
          }
        }
      }
    }
    .navigationTitle(location.name)
    #if os(iOS)
      .navigationBarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button("編集") { isEditing = true }
      }
    }
    .sheet(isPresented: $isEditing) {
      NavigationStack {
        LocationFormView(location: location)
      }
      .presentationDetents([.large])
    }
  }
}
