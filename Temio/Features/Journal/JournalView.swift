import SwiftData
import SwiftUI
import TemioCore

/// 訪問記録を年ごとに振り返るジャーナル画面（要件 §3.3）。
struct JournalView: View {
  @Query(sort: \Visit.visitedAt, order: .reverse) private var visits: [Visit]
  @State private var searchText = ""
  @State private var isAddingVisit = false
  @State private var visitToEdit: Visit?

  private var filtered: [Visit] {
    if searchText.isEmpty { return visits }
    return visits.filter { visit in
      visit.location.name.localizedStandardContains(searchText)
        || (visit.memo?.localizedStandardContains(searchText) ?? false)
        || (visit.shootingTime?.localizedStandardContains(searchText) ?? false)
        || visit.location.tags.contains { $0.name.localizedStandardContains(searchText) }
    }
  }

  /// 年ごとにグループ化した訪問記録。新しい年から順に並ぶ。
  private func yearGroups(from visits: [Visit]) -> [(year: Int, visits: [Visit])] {
    let calendar = Calendar.current
    let grouped = Dictionary(grouping: visits) { visit in
      calendar.component(.year, from: visit.visitedAt)
    }
    return
      grouped
      .map { (year: $0.key, visits: $0.value) }
      .sorted { $0.year > $1.year }
  }

  var body: some View {
    NavigationStack {
      Group {
        let filteredVisits = filtered
        if filteredVisits.isEmpty {
          if searchText.isEmpty {
            ContentUnavailableView(
              "訪問記録がありません",
              systemImage: "book",
              description: Text("訪問した撮影スポットの記録を残しましょう")
            )
          } else {
            ContentUnavailableView.search(text: searchText)
          }
        } else {
          List {
            ForEach(yearGroups(from: filteredVisits), id: \.year) { group in
              Section("\(String(group.year))年") {
                ForEach(group.visits) { visit in
                  NavigationLink {
                    LocationDetailView(location: visit.location)
                  } label: {
                    VisitRow(visit: visit)
                  }
                }
              }
            }
          }
          #if os(iOS)
            .listStyle(.insetGrouped)
          #endif
        }
      }
      .navigationTitle("Journal")
      .searchable(text: $searchText, prompt: "スポット・メモ・タグで検索")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isAddingVisit = true
          } label: {
            Image(systemName: "plus")
          }
          .accessibilityLabel("訪問記録を追加")
        }
      }
      .sheet(isPresented: $isAddingVisit) {
        NavigationStack {
          VisitFormView(visit: nil)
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
  }
}
