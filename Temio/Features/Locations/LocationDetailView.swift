import MapKit
import SwiftData
import SwiftUI
import TemioCore

/// スポットの詳細表示。訪問履歴と撮影予定を時系列で並べる。
struct LocationDetailView: View {
  @Bindable var location: Location
  @Environment(\.modelContext) private var modelContext
  @State private var isEditing = false

  /// 開始日時の新しい順に並べた撮影予定。キャンセル済みは末尾に回す。
  private var visibleSchedules: [Schedule] {
    location.schedules.sorted { lhs, rhs in
      if lhs.status == .canceled && rhs.status != .canceled { return false }
      if lhs.status != .canceled && rhs.status == .canceled { return true }
      return lhs.startsAt > rhs.startsAt
    }
  }

  var body: some View {
    List {
      Section {
        VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
          HStack {
            Image(systemName: location.category.style.symbol)
              .foregroundStyle(location.category.style.tint)
            Text(location.category.displayName)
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
      Section("撮影予定") {
        if visibleSchedules.isEmpty {
          Text("撮影予定はまだありません")
            .foregroundStyle(.secondary)
        } else {
          ForEach(visibleSchedules) { schedule in
            ScheduleRow(schedule: schedule)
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
      ToolbarItem(placement: .secondaryAction) {
        Button {
          openInMaps()
        } label: {
          Label("ナビで開く", systemImage: "location.north.circle")
        }
      }
    }
    .sheet(isPresented: $isEditing) {
      NavigationStack {
        LocationFormView(location: location)
      }
      .presentationDetents([.large])
    }
  }

  /// Apple Maps のナビゲーション画面を起動する（要件 §3.7）。
  private func openInMaps() {
    let coordinate = CLLocationCoordinate2D(
      latitude: location.latitude, longitude: location.longitude)
    let currentLocation = CLLocation(
      coordinate: coordinate, altitude: 0, horizontalAccuracy: 0, verticalAccuracy: 0,
      timestamp: Date())
    let address: MKAddress? =
      if let addressText = location.address {
        MKAddress(fullAddress: addressText, shortAddress: nil)
      } else {
        nil
      }
    let mapItem = MKMapItem(location: currentLocation, address: address)
    mapItem.name = location.name
    mapItem.openInMaps(
      launchOptions: [
        MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
      ])
  }
}
