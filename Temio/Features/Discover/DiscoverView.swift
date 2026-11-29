import SwiftData
import SwiftUI
import TemioCore

/// 登録済みスポットの一覧。Discover タブの本体。
struct DiscoverView: View {
  init() {}

  @Query(sort: \Location.name) private var locations: [Location]
  @State private var searchText = ""
  @State private var isAddingLocation = false

  private var filtered: [Location] {
    if searchText.isEmpty { return locations }
    return locations.filter {
      $0.name.localizedStandardContains(searchText)
        || ($0.address?.localizedStandardContains(searchText) ?? false)
        || $0.tags.contains { $0.name.localizedStandardContains(searchText) }
    }
  }

  var body: some View {
    NavigationStack {
      Group {
        if filtered.isEmpty {
          ContentUnavailableView.search(text: searchText)
        } else {
          List(filtered) { location in
            NavigationLink(value: location) {
              LocationCard(location: location)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
          }
          .listStyle(.plain)
          .scrollContentBackground(.hidden)
        }
      }
      .navigationTitle("Discover")
      .navigationDestination(for: Location.self) { location in
        LocationDetailView(location: location)
      }
      .searchable(text: $searchText, prompt: "スポット名・タグで検索")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isAddingLocation = true
          } label: {
            Image(systemName: "plus")
          }
          .accessibilityLabel("スポットを追加")
        }
      }
      .sheet(isPresented: $isAddingLocation) {
        NavigationStack {
          LocationFormView(location: nil)
        }
        .presentationDetents([.large])
      }
    }
  }
}
