import SwiftData
import SwiftUI
import TemioCore

/// カレンダーの表示条件を絞り込むシート。SpotFilter を組み立てて親画面へ返す。
struct CalendarFilterSheet: View {
  @Binding var filter: SpotFilter
  @Query(sort: \Tag.name) private var allTags: [Tag]
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Form {
        Section("カテゴリ") {
          categoryChips
        }
        Section("タグ") {
          tagChips
          if !filter.tagNames.isEmpty {
            Picker("タグの一致条件", selection: $filter.tagMatch) {
              Text("いずれかを含む（OR）").tag(SpotFilter.TagMatchMode.any)
              Text("すべて含む（AND）").tag(SpotFilter.TagMatchMode.all)
            }
            .pickerStyle(.segmented)
          }
        }
        Section("撮影予定") {
          statusChips
          Toggle("完了した撮影予定を隠す", isOn: $filter.hidesCompletedSchedules)
        }
        Section("期間") {
          yearPicker
        }
      }
      .navigationTitle("フィルタ")
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("リセット") {
            filter = SpotFilter()
          }
          .disabled(filter.isEmpty && filter.hidesCompletedSchedules)
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("完了") { dismiss() }
        }
      }
    }
    .presentationDetents([.medium, .large])
  }

  private var categoryChips: some View {
    FlowChips {
      ForEach(LocationCategory.allCases) { category in
        chip(
          Label(category.displayName, systemImage: category.style.symbol),
          isSelected: filter.categories.contains(category),
          tint: category.style.tint
        ) {
          toggleCategory(category)
        }
      }
    }
  }

  private var tagChips: some View {
    Group {
      if allTags.isEmpty {
        Text("タグがまだありません")
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      } else {
        FlowChips {
          ForEach(allTags) { tag in
            chip(
              Text(tag.name),
              isSelected: filter.tagNames.contains(tag.name),
              tint: .accentColor
            ) {
              toggleTagName(tag.name)
            }
          }
        }
      }
    }
  }

  private var statusChips: some View {
    FlowChips {
      ForEach(ScheduleStatus.allCases) { status in
        chip(
          Text(status.displayName),
          isSelected: filter.scheduleStatuses.contains(status),
          tint: statusTint(status)
        ) {
          toggleStatus(status)
        }
      }
    }
  }

  private var yearPicker: some View {
    Picker("対象年", selection: yearSelectionBinding) {
      Text("指定しない").tag(Int?.none)
      ForEach(AvailableYears.current, id: \.self) { year in
        Text("\(String(year))年").tag(Int?.some(year))
      }
    }
  }

  /// SpotFilter.dateRange の .year ケースと Int? を相互に変換するバインディング。
  private var yearSelectionBinding: Binding<Int?> {
    Binding(
      get: {
        if case .year(let year)? = filter.dateRange { return year }
        return nil
      },
      set: { filter.dateRange = $0.map { .year($0) } }
    )
  }

  private func chip(_ label: some View, isSelected: Bool, tint: Color, action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      label
        .font(TemioTypography.caption)
        .padding(.horizontal, TemioTheme.Spacing.tight)
        .padding(.vertical, 6)
        .background(
          Capsule().fill(isSelected ? AnyShapeStyle(tint.opacity(0.2)) : AnyShapeStyle(.quaternary))
        )
        .overlay(
          Capsule().strokeBorder(isSelected ? tint : .clear, lineWidth: 1)
        )
    }
    .buttonStyle(.plain)
  }

  private func toggleCategory(_ category: LocationCategory) {
    if filter.categories.contains(category) {
      filter.categories.remove(category)
    } else {
      filter.categories.insert(category)
    }
  }

  private func toggleTagName(_ name: String) {
    if filter.tagNames.contains(name) {
      filter.tagNames.remove(name)
    } else {
      filter.tagNames.insert(name)
    }
  }

  private func toggleStatus(_ status: ScheduleStatus) {
    if filter.scheduleStatuses.contains(status) {
      filter.scheduleStatuses.remove(status)
    } else {
      filter.scheduleStatuses.insert(status)
    }
  }

  private func statusTint(_ status: ScheduleStatus) -> Color {
    switch status {
    case .wantToGo: .pink
    case .planned: .blue
    case .completed: .green
    case .canceled: .secondary
    }
  }
}

private enum AvailableYears {
  /// フィルタで選べる年。データに存在しない年も選択できるよう前後 2 年を含める。
  static var current: [Int] {
    let thisYear = Calendar.current.component(.year, from: .now)
    return Array((thisYear - 2)...(thisYear + 2))
  }
}
