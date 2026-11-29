import SwiftData
import SwiftUI
import TemioCore

/// スポットの新規作成・編集フォーム。
struct LocationFormView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss

  /// nil の場合は新規作成。
  let location: Location?

  @State private var name = ""
  @State private var latitudeText = ""
  @State private var longitudeText = ""
  @State private var address = ""
  @State private var category: LocationCategory = .natureLandscape
  @State private var memo = ""
  @State private var selectedTags: Set<Tag> = []

  private var isValid: Bool {
    !name.trimmingCharacters(in: .whitespaces).isEmpty
      && Double(latitudeText) != nil && Double(longitudeText) != nil
  }

  var body: some View {
    Form {
      Section("スポット情報") {
        TextField("スポット名", text: $name)
        TextField("住所（任意）", text: $address)
        Picker("カテゴリ", selection: $category) {
          ForEach(LocationCategory.allCases) { category in
            Label(category.displayName, systemImage: category.style.symbol)
              .foregroundStyle(category.style.tint)
              .tag(category)
          }
        }
      }
      Section("座標") {
        TextField("緯度", text: $latitudeText)
          #if os(iOS)
            .keyboardType(.decimalPad)
          #endif
        TextField("経度", text: $longitudeText)
          #if os(iOS)
            .keyboardType(.decimalPad)
          #endif
      }
      Section("タグ") {
        TagPickerView(selectedTags: $selectedTags)
      }
      Section("メモ") {
        TextField("メモ", text: $memo, axis: .vertical)
          .lineLimit(3...6)
      }
    }
    .navigationTitle(location == nil ? "スポットを追加" : "スポットを編集")
    #if os(iOS)
      .navigationBarTitleDisplayMode(.inline)
    #endif
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("キャンセル", role: .cancel) { dismiss() }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("保存") { save() }
          .disabled(!isValid)
      }
    }
    .onAppear(perform: populate)
  }

  private func populate() {
    guard let location else { return }
    name = location.name
    latitudeText = String(location.latitude)
    longitudeText = String(location.longitude)
    address = location.address ?? ""
    category = location.category
    memo = location.memo ?? ""
    selectedTags = Set(location.tags)
  }

  private func save() {
    let trimmedName = name.trimmingCharacters(in: .whitespaces)
    let latitude = Double(latitudeText)!
    let longitude = Double(longitudeText)!
    let trimmedAddress = address.trimmingCharacters(in: .whitespaces)
    let trimmedMemo = memo.trimmingCharacters(in: .whitespaces)

    if let location {
      location.name = trimmedName
      location.latitude = latitude
      location.longitude = longitude
      location.address = trimmedAddress.isEmpty ? nil : trimmedAddress
      location.category = category
      location.memo = trimmedMemo.isEmpty ? nil : trimmedMemo
      location.tags = Array(selectedTags)
    } else {
      let newLocation = Location(
        name: trimmedName, latitude: latitude, longitude: longitude, category: category)
      newLocation.address = trimmedAddress.isEmpty ? nil : trimmedAddress
      newLocation.memo = trimmedMemo.isEmpty ? nil : trimmedMemo
      newLocation.tags = Array(selectedTags)
      modelContext.insert(newLocation)
    }
    dismiss()
  }
}
