import SwiftData
import SwiftUI
import TemioCore

/// カレンダー・地図で共通の表示条件を絞り込むシート。SpotFilter を組み立てて親画面へ返す。
struct SpotFilterSheet: View {
  @Binding var filter: SpotFilter
  @Query(sort: \Tag.name) private var allTags: [Tag]
  @Environment(\.dismiss) private var dismiss
  /// 全チップ共通の最小の高さ。HIG の 44pt タップターゲットを満たし、Dynamic Type に追従して拡縮する。
  @ScaledMetric(relativeTo: .caption) private var chipMinHeight: CGFloat = 44

  var body: some View {
    NavigationStack {
      Form {
        Section("カテゴリ") {
          categoryChips
        }
        Section {
          timeOfDayChips
        } header: {
          Text("時間帯")
        } footer: {
          Text("スポットに登録された撮影におすすめの時間帯で絞り込みます。")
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
          HStack(spacing: 4) {
            Image(systemName: category.style.symbol)
            Text(category.displayName)
          },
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

  private var timeOfDayChips: some View {
    FlowChips {
      ForEach(SpotTimeOfDay.allCases) { timeOfDay in
        let isSelected = filter.timesOfDay.contains(timeOfDay)
        chip(Text(timeOfDay.displayName), isSelected: isSelected, tint: .accentColor) {
          if isSelected {
            filter.timesOfDay.remove(timeOfDay)
          } else {
            filter.timesOfDay.insert(timeOfDay)
          }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
      }
    }
  }

  private var statusChips: some View {
    FlowChips {
      ForEach(ScheduleStatus.allCases) { status in
        chip(
          Text(status.displayName),
          isSelected: filter.scheduleStatuses.contains(status),
          tint: status.tint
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
        // ラベルの折り返しを潰し、長いラベルも1行に収める。これで全チップの理想高が
        // 最小高さに揃い、FlowLayout の行高が安定する。
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // ラベルを実幅で測らせ、行内の中央に配置する。これがないと Label や Text が
        // 提案幅いっぱいに広がり、理想幅の測定と見た目の中央寄せが崩れる。
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, TemioTheme.Spacing.tight)
        // FlowLayout の統一幅・統一行高の提案を受け、チップを行の大きさいっぱいに広げて揃える。
        .frame(maxWidth: .infinity, minHeight: chipMinHeight, maxHeight: .infinity)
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
}

/// フィルタで選べる年。データに存在しない年も選択できるよう前後 2 年を含める。
private enum AvailableYears {
  static var current: [Int] {
    let thisYear = Calendar.current.component(.year, from: .now)
    return Array((thisYear - 2)...(thisYear + 2))
  }
}
