import MapKit
import SwiftData
import SwiftUI
import TemioCore

/// 登録済みスポットをマーカー表示する主要画面（要件 §3.7）。
struct MapView: View {
  @Query(sort: \Location.name) private var locations: [Location]
  @State private var filter = SpotFilter()
  @State private var selectedLocation: Location?
  @State private var isShowingFilter = false
  @State private var isAddingLocation = false
  @State private var cameraPosition: MapCameraPosition = .automatic
  @State private var mapCenterCoordinate = CLLocationCoordinate2D()

  /// フィルタを適用した表示対象のスポット。
  private var visibleLocations: [Location] {
    filter.apply(to: locations)
  }

  var body: some View {
    NavigationStack {
      Map(position: $cameraPosition, selection: $selectedLocation) {
        ForEach(visibleLocations) { location in
          Marker(
            location.name, systemImage: location.category.style.symbol,
            coordinate: CLLocationCoordinate2D(
              latitude: location.latitude, longitude: location.longitude)
          )
          .tint(location.category.style.tint)
          .tag(location)
        }
      }
      .mapStyle(.standard(elevation: .realistic))
      .mapControls {
        MapUserLocationButton()
        MapCompass()
        MapScaleView()
      }
      .overlay(alignment: .bottomTrailing) {
        filterBadge
      }
      .overlay {
        if !isAddingLocation {
          Image(systemName: "plus.viewfinder")
            .font(.title2)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        }
      }
      .onMapCameraChange { context in
        mapCenterCoordinate = context.camera.centerCoordinate
      }
      .safeAreaInset(edge: .bottom) {
        if let selectedLocation {
          SelectedLocationBar(location: selectedLocation)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }
      .animation(.default, value: selectedLocation)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isShowingFilter = true
          } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
              .symbolVariant(filter.isEmpty ? .none : .fill)
          }
          .accessibilityLabel("フィルタ")
        }
        ToolbarItem(placement: .secondaryAction) {
          Button {
            isAddingLocation = true
          } label: {
            Label("スポットを追加", systemImage: "plus")
          }
        }
      }
      .sheet(isPresented: $isShowingFilter) {
        MapFilterSheet(filter: $filter)
      }
      .sheet(isPresented: $isAddingLocation) {
        NavigationStack {
          LocationFormView(location: nil, initialCoordinate: mapCenterCoordinate)
        }
        .presentationDetents([.large])
      }
    }
  }

  /// 有効なフィルタ条件の数を示すバッジ。
  private var filterBadge: some View {
    Group {
      if !filter.isEmpty {
        Text("\(filter.conditionCount)")
          .font(TemioTypography.caption.weight(.bold))
          .padding(TemioTheme.Spacing.tight / 2)
          .background(Circle().fill(Color.accentColor))
          .foregroundStyle(.white)
      }
    }
    .padding(TemioTheme.Spacing.standard)
  }
}

/// 地図の下端に表示する選択中スポットの要約バー。タップで詳細を開く。
private struct SelectedLocationBar: View {
  let location: Location
  @State private var isShowingDetail = false

  var body: some View {
    Button {
      isShowingDetail = true
    } label: {
      HStack(spacing: TemioTheme.Spacing.tight) {
        Image(systemName: location.category.style.symbol)
          .foregroundStyle(location.category.style.tint)
        VStack(alignment: .leading, spacing: 2) {
          Text(location.name)
            .font(TemioTypography.heading)
            .lineLimit(1)
          if let address = location.address, !address.isEmpty {
            Text(address)
              .font(TemioTypography.caption)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
        }
        Spacer()
        Image(systemName: "chevron.forward")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      .padding(TemioTheme.Spacing.edge)
      .background(
        .regularMaterial, in: RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.card))
    }
    .buttonStyle(.plain)
    .padding(.horizontal, TemioTheme.Spacing.edge)
    .padding(.bottom, TemioTheme.Spacing.tight)
    .sheet(isPresented: $isShowingDetail) {
      NavigationStack {
        LocationDetailView(location: location)
      }
      .presentationDetents([.large])
    }
  }
}

extension SpotFilter {
  /// フィルタに設定された絞り込み条件の数。バッジ表示に使う。
  var conditionCount: Int {
    var count = 0
    if !categories.isEmpty { count += 1 }
    if !tagNames.isEmpty { count += 1 }
    if !scheduleStatuses.isEmpty { count += 1 }
    if dateRange != nil { count += 1 }
    return count
  }
}
