import MapKit
import SwiftData
import SwiftUI
import TemioCore

/// スポットの詳細表示。訪問履歴と撮影予定を時系列で並べる。
struct LocationDetailView: View {
  @Bindable var location: Location
  @Environment(\.modelContext) private var modelContext
  @State private var isEditing = false
  @State private var isAddingSchedule = false
  @State private var isAddingVisit = false
  @State private var visitToEdit: Visit?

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
          if let bestSeason = bestSeasonText {
            Label(bestSeason, systemImage: "leaf")
              .font(TemioTypography.caption)
              .foregroundStyle(.pink)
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
      if !location.photos.isEmpty {
        Section("写真") {
          PhotoGalleryView(photos: location.photos)
        }
      }
      if let source = location.source {
        Section("共有元・参考画像") {
          if let previewURL = source.previewImageURL, let caption = source.title {
            VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
              Text(caption)
                .font(TemioTypography.body)
              AsyncImage(url: previewURL) { phase in
                switch phase {
                case .success(let image):
                  image
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip))
                case .empty:
                  ZStack {
                    Rectangle().fill(.quaternary)
                    ProgressView()
                  }
                  .frame(height: 180)
                  .clipShape(RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip))
                case .failure:
                  Label("読み込めません", systemImage: "wifi.exclamationmark")
                    .font(TemioTypography.caption)
                    .foregroundStyle(.secondary)
                @unknown default:
                  EmptyView()
                }
              }
            }
          }
          Link(destination: source.url) {
            Label(source.title ?? source.url.absoluteString, systemImage: "link")
              .font(TemioTypography.caption)
              .lineLimit(1)
          }
        }
      }
      Section {
        if location.visits.isEmpty {
          Text("まだ訪問記録がありません")
            .foregroundStyle(.secondary)
        } else {
          ForEach(location.visits.sorted(by: { $0.visitedAt > $1.visitedAt })) { visit in
            Button {
              visitToEdit = visit
            } label: {
              VisitRow(visit: visit)
            }
            .buttonStyle(.plain)
          }
        }
      } header: {
        Text("訪問履歴")
      }
      Section {
        if visibleSchedules.isEmpty {
          Text("撮影予定はまだありません")
            .foregroundStyle(.secondary)
        } else {
          ForEach(visibleSchedules) { schedule in
            ScheduleRow(schedule: schedule)
          }
        }
      } header: {
        Text("撮影予定")
      }
    }
    .navigationTitle(location.name)
    #if os(iOS)
      .navigationBarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Menu {
          Button {
            isAddingSchedule = true
          } label: {
            Label("撮影予定を追加", systemImage: "calendar.badge.plus")
          }
          Button {
            isAddingVisit = true
          } label: {
            Label("訪問記録を追加", systemImage: "book.badge.plus")
          }
          Button {
            isEditing = true
          } label: {
            Label("編集", systemImage: "pencil")
          }
        } label: {
          Image(systemName: "plus")
        }
        .accessibilityLabel("撮影予定・訪問記録を追加")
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
    .sheet(isPresented: $isAddingSchedule) {
      NavigationStack {
        ScheduleFormView(schedule: nil, initialLocation: location)
      }
      .presentationDetents([.large])
    }
    .sheet(isPresented: $isAddingVisit) {
      NavigationStack {
        VisitFormView(visit: nil, initialDate: .now)
      }
      .presentationDetents([.large])
    }
    .sheet(item: $visitToEdit) { visit in
      NavigationStack {
        VisitFormView(visit: visit)
      }
      .presentationDetents([.large])
    }
  }

  /// ベストシーズンの表示テキスト（例: 4月1日 – 4月30日）。
  private var bestSeasonText: String? {
    guard let start = location.bestSeasonStart, let end = location.bestSeasonEnd else {
      return nil
    }
    let format = Date.FormatStyle(date: .abbreviated, time: .omitted)
    return "\(start.formatted(format)) – \(end.formatted(format))"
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
