import MapKit
import PhotosUI
import SwiftData
import SwiftUI
import TemioCore

/// スポットの新規作成・編集フォーム。
struct LocationFormView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss

  /// nil の場合は新規作成。
  let location: Location?

  /// 新規作成時に座標欄へ事前入力する値。地図画面から呼ぶ場合に利用する。
  let initialCoordinate: CLLocationCoordinate2D?

  /// 新規作成時に紐付ける Inbox の共有元。Inbox 昇格時に利用する。
  let initialSource: Source?

  @State private var name = ""
  @State private var latitudeText = ""
  @State private var longitudeText = ""
  @State private var address = ""
  @State private var category: LocationCategory = .natureLandscape
  @State private var memo = ""
  @State private var selectedTags: Set<Tag> = []
  @State private var hasBestSeason = false
  @State private var bestSeasonStart: Date
  @State private var bestSeasonEnd: Date
  @State private var pickedItems: [PhotosPickerItem] = []
  @State private var referenceURLText = ""
  @State private var referenceCaption = ""
  init(
    location: Location?,
    initialCoordinate: CLLocationCoordinate2D? = nil,
    initialSource: Source? = nil
  ) {
    self.location = location
    self.initialCoordinate = initialCoordinate
    self.initialSource = initialSource
    _bestSeasonStart = State(
      initialValue: location?.bestSeasonStart
        ?? Calendar.current.date(from: DateComponents(month: 4, day: 1)) ?? .now)
    _bestSeasonEnd = State(
      initialValue: location?.bestSeasonEnd
        ?? Calendar.current.date(from: DateComponents(month: 4, day: 30)) ?? .now)
  }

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
      Section {
        Toggle("ベストシーズンを記録", isOn: $hasBestSeason)
        if hasBestSeason {
          DatePicker("始まりの目安", selection: $bestSeasonStart, displayedComponents: .date)
          DatePicker(
            "終わりの目安", selection: $bestSeasonEnd, in: bestSeasonStart..., displayedComponents: .date)
        }
      } header: {
        Text("ベストシーズン")
      } footer: {
        Text("桜の満開期など、最も美しい時期の目安を記録します。")
      }
      Section("メモ") {
        TextField("メモ", text: $memo, axis: .vertical)
          .lineLimit(3...6)
      }
      photoSection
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

  /// 撮影した写真の添付と参考画像 URL の登録（要件 §3.5 / Phase 5）。
  @ViewBuilder
  private var photoSection: some View {
    Section {
      PhotosPicker(
        selection: $pickedItems,
        maxSelectionCount: 10,
        matching: .images
      ) {
        Label("自分の写真を追加", systemImage: "photo.badge.plus")
      }
      if !pickedItems.isEmpty {
        Text("\(pickedItems.count)枚を選択中")
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
      }
    } header: {
      Text("自分の写真")
    } footer: {
      Text("撮影済みの写真をスポットに紐付けます。")
    }
    Section {
      TextField("参考画像のURL", text: $referenceURLText)
        #if os(iOS)
          .keyboardType(.URL)
          .textInputAutocapitalization(.never)
        #endif
        .autocorrectionDisabled()
      TextField("キャプション（任意）", text: $referenceCaption)
    } header: {
      Text("参考画像")
    } footer: {
      Text("Web で見つけた参考画像の URL を登録できます。")
    }
  }

  private func populate() {
    if let initialCoordinate, location == nil {
      latitudeText = String(initialCoordinate.latitude)
      longitudeText = String(initialCoordinate.longitude)
      return
    }
    if location == nil, let initialSource {
      // Inbox 昇格: タイトルとメモを事前入力し、座標はユーザーが補完する。
      if let title = initialSource.title, !title.isEmpty {
        name = title
      }
      if let excerpt = initialSource.excerpt, !excerpt.isEmpty {
        memo = excerpt
      }
      return
    }
    guard let location else { return }
    name = location.name
    latitudeText = String(location.latitude)
    longitudeText = String(location.longitude)
    address = location.address ?? ""
    category = location.category
    memo = location.memo ?? ""
    selectedTags = Set(location.tags)
    hasBestSeason = location.bestSeasonStart != nil || location.bestSeasonEnd != nil
    if let bestSeasonStart = location.bestSeasonStart {
      self.bestSeasonStart = bestSeasonStart
    }
    if let bestSeasonEnd = location.bestSeasonEnd {
      self.bestSeasonEnd = bestSeasonEnd
    }
    if let source = location.source, let url = source.previewImageURL {
      referenceURLText = url.absoluteString
      referenceCaption = source.title ?? ""
    }
  }

  private func save() {
    let trimmedName = name.trimmingCharacters(in: .whitespaces)
    guard let latitude = Double(latitudeText), let longitude = Double(longitudeText) else {
      return
    }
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
      location.bestSeasonStart = hasBestSeason ? bestSeasonStart : nil
      location.bestSeasonEnd = hasBestSeason ? bestSeasonEnd : nil
      attachPhotos(to: location)
      attachReferenceImage(to: location)
    } else {
      let newLocation = Location(
        name: trimmedName, latitude: latitude, longitude: longitude, category: category)
      newLocation.address = trimmedAddress.isEmpty ? nil : trimmedAddress
      newLocation.memo = trimmedMemo.isEmpty ? nil : trimmedMemo
      newLocation.tags = Array(selectedTags)
      newLocation.bestSeasonStart = hasBestSeason ? bestSeasonStart : nil
      newLocation.bestSeasonEnd = hasBestSeason ? bestSeasonEnd : nil
      if let initialSource {
        newLocation.source = initialSource
        initialSource.location = newLocation
      }
      modelContext.insert(newLocation)
      attachPhotos(to: newLocation)
      attachReferenceImage(to: newLocation)
    }

    try? modelContext.save()
    dismiss()
  }

  /// 選択された写真を Photo(kind: .own) としてスポットに紐付ける。
  private func attachPhotos(to location: Location) {
    for item in pickedItems {
      guard let assetIdentifier = item.itemIdentifier else { continue }
      let photo = Photo(kind: .own, assetIdentifier: assetIdentifier)
      photo.location = location
      location.photos.append(photo)
    }
    pickedItems = []
  }

  /// 参考画像 URL を Source (previewImageURL) として紐付ける（要件 §3.1「参考URL」「参考画像」）。
  private func attachReferenceImage(to location: Location) {
    let trimmedURL = referenceURLText.trimmingCharacters(in: .whitespaces)
    guard let url = URL(string: trimmedURL), url.host != nil || url.isFileURL else { return }
    let trimmedCaption = referenceCaption.trimmingCharacters(in: .whitespaces)
    if let source = location.source {
      source.previewImageURL = url
      if !trimmedCaption.isEmpty {
        source.title = trimmedCaption
      }
    } else {
      let source = Source(
        url: url, title: trimmedCaption.isEmpty ? nil : trimmedCaption, previewImageURL: url)
      source.location = location
      location.source = source
      modelContext.insert(source)
    }
    referenceURLText = ""
    referenceCaption = ""
  }
}
