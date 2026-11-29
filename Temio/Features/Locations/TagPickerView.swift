import SwiftData
import SwiftUI
import TemioCore

/// 既存タグから選択、または新しいタグを作成するピッカー。
struct TagPickerView: View {
  @Binding var selectedTags: Set<Tag>
  @Environment(\.modelContext) private var modelContext
  @Query(sort: \Tag.name) private var allTags: [Tag]
  @State private var newTagName = ""

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
      if allTags.isEmpty {
        Text("タグがありません。下の欄から作成できます。")
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: TemioTheme.Spacing.tight / 2) {
            ForEach(allTags) { tag in
              Button {
                toggle(tag)
              } label: {
                Text(tag.name)
                  .font(TemioTypography.caption)
                  .padding(.horizontal, TemioTheme.Spacing.tight)
                  .padding(.vertical, 6)
                  .background(
                    Capsule().fill(
                      selectedTags.contains(tag)
                        ? AnyShapeStyle(Color.accentColor.opacity(0.2)) : AnyShapeStyle(.quaternary)
                    )
                  )
                  .overlay(
                    Capsule().strokeBorder(
                      selectedTags.contains(tag) ? Color.accentColor : .clear, lineWidth: 1))
              }
              .buttonStyle(.plain)
            }
          }
        }
      }
      HStack {
        TextField("新しいタグ", text: $newTagName)
          .onSubmit(addNewTag)
        Button {
          addNewTag()
        } label: {
          Image(systemName: "plus.circle.fill")
        }
        .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
        .accessibilityLabel("タグを作成")
      }
    }
    .padding(.vertical, 4)
  }

  private func toggle(_ tag: Tag) {
    if selectedTags.contains(tag) {
      selectedTags.remove(tag)
    } else {
      selectedTags.insert(tag)
    }
  }

  private func addNewTag() {
    let trimmed = newTagName.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty else { return }
    if let existing = allTags.first(where: { $0.name == trimmed }) {
      selectedTags.insert(existing)
    } else {
      let tag = Tag(name: trimmed)
      modelContext.insert(tag)
      selectedTags.insert(tag)
    }
    newTagName = ""
  }
}
