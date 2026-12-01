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
  @State private var wasAddressAutofilled = false
  @State private var addressWasEdited = false
  @State private var isLookingUpAddress = false
  @State private var addressLookupFailed = false
  @State private var category: LocationCategory = .natureLandscape
  @State private var timeOfDay: SpotTimeOfDay?
  @State private var memo = ""
  @State private var selectedTags: Set<Tag> = []
  @State private var hasBestSeason = false
  @State private var bestSeasonStart: Date
  @State private var bestSeasonEnd: Date
  @State private var pickedItems: [PhotosPickerItem] = []
  @State private var referenceURLText = ""
  @State private var referenceCaption = ""
  @State private var saveError: String?

  private var isValid: Bool {
    !trimmedName.isEmpty && Double(latitudeText) != nil && Double(longitudeText) != nil
  }

  private var trimmedName: String {
    name.trimmingCharacters(in: .whitespaces)
  }

  private var trimmedAddress: String {
    address.trimmingCharacters(in: .whitespaces)
  }

  private var editableAddress: Binding<String> {
    Binding(
      get: { address },
      set: {
        address = $0
        addressWasEdited = true
        wasAddressAutofilled = false
        addressLookupFailed = false
      })
  }

  private var trimmedMemo: String {
    memo.trimmingCharacters(in: .whitespaces)
  }

  init(
    location: Location?,
    initialCoordinate: CLLocationCoordinate2D? = nil,
    initialSource: Source? = nil
  ) {
    self.location = location
    self.initialCoordinate = initialCoordinate
    self.initialSource = initialSource
    _timeOfDay = State(initialValue: location?.timeOfDay)
    let fallbackStart = Calendar.current.date(from: DateComponents(month: 4, day: 1)) ?? .now
    let fallbackEnd = Calendar.current.date(from: DateComponents(month: 4, day: 30)) ?? .now

    if let location {
      _name = State(initialValue: location.name)
      _latitudeText = State(initialValue: String(location.latitude))
      _longitudeText = State(initialValue: String(location.longitude))
      _address = State(initialValue: location.address ?? "")
      _category = State(initialValue: location.category)
      _memo = State(initialValue: location.memo ?? "")
      _selectedTags = State(initialValue: Set(location.tags))
      _hasBestSeason = State(
        initialValue: location.bestSeasonStart != nil || location.bestSeasonEnd != nil)
      _bestSeasonStart = State(initialValue: location.bestSeasonStart ?? fallbackStart)
      _bestSeasonEnd = State(initialValue: location.bestSeasonEnd ?? fallbackEnd)
      if let source = location.source, let url = source.previewImageURL {
        _referenceURLText = State(initialValue: url.absoluteString)
        _referenceCaption = State(initialValue: source.title ?? "")
      }
    } else if let initialCoordinate {
      _latitudeText = State(initialValue: String(initialCoordinate.latitude))
      _longitudeText = State(initialValue: String(initialCoordinate.longitude))
      _bestSeasonStart = State(initialValue: fallbackStart)
      _bestSeasonEnd = State(initialValue: fallbackEnd)
    } else {
      // Inbox 昇格: タイトルとメモを事前入力し、座標はユーザーが補完する。
      if let initialSource {
        if let title = initialSource.title, !title.isEmpty {
          _name = State(initialValue: title)
        }
        if let excerpt = initialSource.excerpt, !excerpt.isEmpty {
          _memo = State(initialValue: excerpt)
        }
      }
      _bestSeasonStart = State(initialValue: fallbackStart)
      _bestSeasonEnd = State(initialValue: fallbackEnd)
    }
  }

  var body: some View {
    Form {
      Section("スポット情報") {
        TextField("スポット名", text: $name)
        TextField("住所（任意）", text: editableAddress)
        if isLookingUpAddress && !addressWasEdited {
          ProgressView("住所を取得中")
        } else if addressLookupFailed {
          Text("住所を取得できませんでした。手入力できます。")
            .font(TemioTypography.caption)
            .foregroundStyle(.secondary)
        }
        Picker("カテゴリ", selection: $category) {
          ForEach(LocationCategory.allCases) { category in
            Label(category.displayName, systemImage: category.style.symbol)
              .foregroundStyle(category.style.tint)
              .tag(category)
          }
        }
        Picker("撮影におすすめの時間帯", selection: $timeOfDay) {
          Text("指定しない").tag(SpotTimeOfDay?.none)
          ForEach(SpotTimeOfDay.allCases) { timeOfDay in
            Text(timeOfDay.displayName).tag(SpotTimeOfDay?.some(timeOfDay))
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
      PhotoPickerSection(
        pickedItems: $pickedItems,
        referenceURLText: $referenceURLText,
        referenceCaption: $referenceCaption
      )
    }
    .task { await autofillAddressFromMap() }
    .onChange(of: [latitudeText, longitudeText]) {
      if wasAddressAutofilled {
        address = ""
        wasAddressAutofilled = false
      }
      addressLookupFailed = false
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
    .alert("スポットを保存できませんでした", item: $saveError) { _ in
      Button("OK", role: .cancel) {}
    } message: { message in
      Text(message)
    }
  }

  private func autofillAddressFromMap() async {
    guard location == nil, let initialCoordinate, !addressWasEdited, address.isEmpty else { return }
    let coordinateTexts = [String(initialCoordinate.latitude), String(initialCoordinate.longitude)]
    guard coordinateTexts == [latitudeText, longitudeText] else { return }

    let mapLocation = CLLocation(
      latitude: initialCoordinate.latitude, longitude: initialCoordinate.longitude)
    guard let request = MKReverseGeocodingRequest(location: mapLocation) else {
      addressLookupFailed = true
      return
    }

    isLookingUpAddress = true
    defer { isLookingUpAddress = false }
    do {
      let items = try await request.mapItems
      try Task.checkCancellation()
      guard !addressWasEdited, coordinateTexts == [latitudeText, longitudeText] else { return }
      if let result = items.first?.address?.fullAddress, !result.isEmpty {
        address = result
        wasAddressAutofilled = true
      } else {
        addressLookupFailed = true
      }
    } catch {
      guard !Task.isCancelled, !addressWasEdited, coordinateTexts == [latitudeText, longitudeText]
      else { return }
      addressLookupFailed = true
    }
  }

  private func save() {
    guard let latitude = Double(latitudeText), let longitude = Double(longitudeText) else {
      return
    }

    if let location {
      apply(
        to: location, latitude: latitude, longitude: longitude,
        linkSource: nil)
    } else {
      let newLocation = Location(
        name: trimmedName, latitude: latitude, longitude: longitude, category: category)
      modelContext.insert(newLocation)
      apply(
        to: newLocation, latitude: latitude, longitude: longitude,
        linkSource: initialSource)
    }

    do {
      try modelContext.save()
      dismiss()
    } catch {
      modelContext.rollback()
      saveError = error.localizedDescription
    }
  }

  /// 保存内容を Location へ反映する。新規作成時は initialSource をここで紐付ける。
  private func apply(
    to location: Location,
    latitude: Double,
    longitude: Double,
    linkSource: Source?
  ) {
    location.name = trimmedName
    location.latitude = latitude
    location.longitude = longitude
    location.address = trimmedAddress.isEmpty ? nil : trimmedAddress
    location.category = category
    location.timeOfDay = timeOfDay
    location.memo = trimmedMemo.isEmpty ? nil : trimmedMemo
    location.tags = Array(selectedTags)
    location.bestSeasonStart = hasBestSeason ? bestSeasonStart : nil
    location.bestSeasonEnd = hasBestSeason ? bestSeasonEnd : nil
    if let linkSource {
      location.source = linkSource
      linkSource.location = location
    }
    attachPhotos(to: location)
    attachReferenceImage(to: location)
  }

  /// 選択された写真を Photo(kind: .own) としてスポットに紐付ける。
  private func attachPhotos(to location: Location) {
    for item in pickedItems {
      guard let assetIdentifier = item.itemIdentifier else { continue }
      let photo = Photo(kind: .own, assetIdentifier: assetIdentifier)
      photo.location = location
      location.photos.append(photo)
    }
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
  }
}

/// 撮影した写真の添付と参考画像 URL の登録（要件 §3.5 / Phase 5）。
private struct PhotoPickerSection: View {
  @Binding var pickedItems: [PhotosPickerItem]
  @Binding var referenceURLText: String
  @Binding var referenceCaption: String

  var body: some View {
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
}
