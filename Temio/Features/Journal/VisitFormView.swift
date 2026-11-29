import PhotosUI
import SwiftData
import SwiftUI
import TemioCore

/// 訪問記録の新規作成・編集フォーム（要件 §3.3）。
struct VisitFormView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  @Query(sort: \Location.name) private var locations: [Location]

  /// nil の場合は新規作成。
  let visit: Visit?

  /// 新規作成時に訪問日へ事前入力する値。カレンダーの日付選択から呼ぶ場合に利用する。
  let initialDate: Date

  @State private var selectedLocation: Location?
  @State private var visitedAt: Date
  @State private var rating: Int
  @State private var shootingTime = ""
  @State private var memo = ""
  @State private var weatherSummary = ""
  @State private var bloomingStatus = ""
  @State private var foliageStatus = ""
  @State private var pickedItems: [PhotosPickerItem] = []

  init(visit: Visit?, initialDate: Date = .now) {
    self.visit = visit
    self.initialDate = initialDate
    _selectedLocation = State(initialValue: visit?.location)
    _visitedAt = State(initialValue: visit?.visitedAt ?? initialDate)
    _rating = State(initialValue: visit?.rating ?? 0)
    _shootingTime = State(initialValue: visit?.shootingTime ?? "")
    _memo = State(initialValue: visit?.memo ?? "")
    _weatherSummary = State(initialValue: visit?.environment?.weatherSummary ?? "")
    _bloomingStatus = State(initialValue: visit?.environment?.bloomingStatus ?? "")
    _foliageStatus = State(initialValue: visit?.environment?.foliageStatus ?? "")
  }

  private var isValid: Bool {
    selectedLocation != nil
  }

  var body: some View {
    Form {
      Section("スポット") {
        Picker("訪問スポット", selection: $selectedLocation) {
          Text("選択してください").tag(Location?.none)
          ForEach(locations) { location in
            Text(location.name).tag(Location?.some(location))
          }
        }
      }
      Section("訪問日時") {
        DatePicker("訪問日時", selection: $visitedAt)
      }
      Section("評価・撮影時間") {
        Picker("評価", selection: $rating) {
          Text("未評価").tag(0)
          ForEach(1...5, id: \.self) { value in
            Text(String(repeating: "★", count: value)).tag(value)
          }
        }
        TextField("撮影時間（例: 早朝・夕暮れ）", text: $shootingTime)
      }
      Section("作例") {
        PhotosPicker(
          selection: $pickedItems,
          maxSelectionCount: 10,
          matching: .images
        ) {
          Label("写真を選択", systemImage: "photo.on.rectangle")
        }
        if !pickedItems.isEmpty {
          Text("\(pickedItems.count)枚を選択中")
            .font(TemioTypography.caption)
            .foregroundStyle(.secondary)
        }
      }
      Section("自然環境（実際の観測）") {
        TextField("天候", text: $weatherSummary)
        TextField("開花状況（任意）", text: $bloomingStatus)
        TextField("紅葉状況（任意）", text: $foliageStatus)
      }
      Section("メモ") {
        TextField("メモ", text: $memo, axis: .vertical)
          .lineLimit(3...6)
      }
    }
    .navigationTitle(visit == nil ? "訪問記録を追加" : "訪問記録を編集")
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
  }

  private func save() {
    guard let selectedLocation else { return }
    let trimmedShootingTime = shootingTime.trimmingCharacters(in: .whitespaces)
    let trimmedMemo = memo.trimmingCharacters(in: .whitespaces)
    let trimmedWeather = weatherSummary.trimmingCharacters(in: .whitespaces)
    let trimmedBlooming = bloomingStatus.trimmingCharacters(in: .whitespaces)
    let trimmedFoliage = foliageStatus.trimmingCharacters(in: .whitespaces)

    if let visit {
      visit.location = selectedLocation
      visit.visitedAt = visitedAt
      visit.rating = rating > 0 ? rating : nil
      visit.shootingTime = trimmedShootingTime.isEmpty ? nil : trimmedShootingTime
      visit.memo = trimmedMemo.isEmpty ? nil : trimmedMemo
      syncEnvironment(
        for: visit, weather: trimmedWeather, blooming: trimmedBlooming,
        foliage: trimmedFoliage)
      attachWorks(to: visit)
    } else {
      let newVisit = Visit(
        location: selectedLocation,
        visitedAt: visitedAt,
        memo: trimmedMemo.isEmpty ? nil : trimmedMemo,
        rating: rating > 0 ? rating : nil,
        shootingTime: trimmedShootingTime.isEmpty ? nil : trimmedShootingTime
      )
      modelContext.insert(newVisit)
      syncEnvironment(
        for: newVisit, weather: trimmedWeather, blooming: trimmedBlooming,
        foliage: trimmedFoliage)
      attachWorks(to: newVisit)
    }
    dismiss()
  }

  /// 記入欄がすべて空なら環境記録を削り、1つでも入力があれば更新する。
  private func syncEnvironment(for visit: Visit, weather: String, blooming: String, foliage: String)
  {
    if weather.isEmpty && blooming.isEmpty && foliage.isEmpty {
      visit.environment = nil
      return
    }
    if let environment = visit.environment {
      environment.weatherSummary = weather.isEmpty ? nil : weather
      environment.bloomingStatus = blooming.isEmpty ? nil : blooming
      environment.foliageStatus = foliage.isEmpty ? nil : foliage
    } else {
      visit.environment = EnvironmentalCondition(
        weatherSummary: weather.isEmpty ? nil : weather,
        bloomingStatus: blooming.isEmpty ? nil : blooming,
        foliageStatus: foliage.isEmpty ? nil : foliage
      )
    }
  }

  /// 選択された作例写真を Photo(kind: .work) として紐付ける。
  private func attachWorks(to visit: Visit) {
    for item in pickedItems {
      guard let assetIdentifier = item.itemIdentifier else { continue }
      let photo = Photo(kind: .work, assetIdentifier: assetIdentifier)
      visit.works.append(photo)
    }
    pickedItems = []
  }
}
