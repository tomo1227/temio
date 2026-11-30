import SwiftData
import SwiftUI
import TemioCore

/// Inbox の未整理情報を表すバリューオブジェクト。昇格シートの提示に使う。
struct InboxPromotionItem: Identifiable {
  let id = UUID()
  let source: Source
}

/// Discover タブ: 登録済みスポット一覧と Inbox（未整理の共有情報）。
struct DiscoverView: View {
  @Environment(\.modelContext) private var modelContext
  @Query(sort: \Location.name) private var locations: [Location]
  @Query(
    filter: #Predicate<Source> { source in
      source.location == nil
    },
    sort: \Source.capturedAt, order: .reverse
  ) private var inboxSources: [Source]
  @State private var searchText = ""
  @State private var isAddingLocation = false
  @State private var promotionTarget: InboxPromotionItem?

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
        let filteredLocations = filtered
        if filteredLocations.isEmpty && inboxSources.isEmpty {
          ContentUnavailableView.search(text: searchText)
        } else {
          inboxList(filteredLocations)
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
      .sheet(item: $promotionTarget) { item in
        NavigationStack {
          LocationFormView(location: nil, initialSource: item.source)
        }
        .presentationDetents([.large])
      }
    }
  }

  private func inboxList(_ filteredLocations: [Location]) -> some View {
    List {
      Section {
        ForEach(filteredLocations) { location in
          NavigationLink(value: location) {
            LocationCard(location: location)
              .listRowInsets(EdgeInsets())
              .listRowBackground(Color.clear)
          }
        }
      } header: {
        Text("スポット")
      }
      if !inboxSources.isEmpty {
        Section {
          ForEach(inboxSources) { source in
            SourceRow(source: source)
              .listRowInsets(EdgeInsets())
              .listRowBackground(Color.clear)
              .swipeActions {
                Button {
                  promote(source)
                } label: {
                  Label("昇格", systemImage: "arrow.up.forward.square")
                }
                .tint(.accentColor)
                Button(role: .destructive) {
                  deleteInboxSource(source)
                } label: {
                  Label("削除", systemImage: "trash")
                }
              }
          }
        } header: {
          Text("Inbox")
        } footer: {
          Text("共有で追加された未整理の情報です。スワイプでスポットに昇格できます。")
        }
      }
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
  }

  private func promote(_ source: Source) {
    promotionTarget = InboxPromotionItem(source: source)
  }

  private func deleteInboxSource(_ source: Source) {
    guard source.location == nil else { return }
    modelContext.delete(source)
  }
}
