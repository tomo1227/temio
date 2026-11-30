import SwiftData
import SwiftUI
import TemioCore

/// 撮影予定の新規作成・編集フォーム（要件 §3.4）。
struct ScheduleFormView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  @Query(sort: \Location.name) private var locations: [Location]

  /// nil の場合は新規作成。
  let schedule: Schedule?

  /// 編集対象の撮影予定に紐づくスポット（編集時のみ使用）。
  let initialLocation: Location?

  /// 新規作成時に開始日時へ事前入力する値。カレンダーの日付選択から呼ぶ場合に利用する。
  let initialDate: Date

  @State private var selectedLocation: Location?
  @State private var startsAt: Date
  @State private var endsAt: Date
  @State private var status: ScheduleStatus = .planned
  @State private var category: LocationCategory?
  @State private var selectedTags: Set<Tag> = []
  @State private var memo = ""
  @State private var hasReminder = false
  @State private var reminderDate: Date

  /// フォームの有効性。スポット未選択・日時逆転を弾く。
  private var isValid: Bool {
    guard selectedLocation != nil else { return false }
    return endsAt > startsAt
  }

  init(
    schedule: Schedule?,
    initialLocation: Location? = nil,
    initialDate: Date = .now
  ) {
    self.schedule = schedule
    self.initialLocation = initialLocation
    self.initialDate = initialDate
    _selectedLocation = State(initialValue: schedule?.location ?? initialLocation)
    _startsAt = State(initialValue: schedule?.startsAt ?? initialDate)
    let initialEnd =
      schedule?.endsAt ?? initialDate.addingTimeInterval(60 * 60)
    _endsAt = State(initialValue: initialEnd)
    _status = State(initialValue: schedule?.status ?? .planned)
    _category = State(initialValue: schedule?.category)
    _selectedTags = State(initialValue: Set(schedule?.tags ?? []))
    _memo = State(initialValue: schedule?.memo ?? "")
    _hasReminder = State(initialValue: schedule?.reminderDate != nil)
    _reminderDate = State(initialValue: schedule?.reminderDate ?? initialDate)
  }

  var body: some View {
    Form {
      Section("スポット") {
        Picker("撮影スポット", selection: $selectedLocation) {
          Text("選択してください").tag(Location?.none)
          ForEach(locations) { location in
            Text(location.name).tag(Location?.some(location))
          }
        }
      }
      Section("日時") {
        DatePicker("開始", selection: $startsAt)
        DatePicker("終了", selection: $endsAt, in: startsAt...)
      }
      Section("ステータス") {
        Picker("ステータス", selection: $status) {
          ForEach(ScheduleStatus.allCases) { scheduleStatus in
            Text(scheduleStatus.displayName).tag(scheduleStatus)
          }
        }
        .pickerStyle(.segmented)
      }
      Section("撮影カテゴリ") {
        Picker("撮影カテゴリ", selection: $category) {
          Text("指定しない").tag(LocationCategory?.none)
          ForEach(LocationCategory.allCases) { locationCategory in
            Text(locationCategory.displayName).tag(LocationCategory?.some(locationCategory))
          }
        }
      }
      Section("タグ") {
        TagPickerView(selectedTags: $selectedTags)
      }
      Section("メモ") {
        TextField("メモ", text: $memo, axis: .vertical)
          .lineLimit(3...6)
      }
      Section {
        Toggle("リマインダー", isOn: $hasReminder)
        if hasReminder {
          DatePicker("通知日時", selection: $reminderDate, in: .now...)
        }
      } footer: {
        Text("撮影前に通知を受け取ります。")
      }
    }
    .navigationTitle(schedule == nil ? "撮影予定を追加" : "撮影予定を編集")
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
    .onChange(of: hasReminder) {
      syncReminderDefault()
    }
    .onChange(of: startsAt) { _, newStart in
      keepEndAfterStart(newStart)
    }
  }

  /// 新規作成時のみ、地図やカレンダーから渡された初期スポットを反映する。
  private func populate() {
    guard schedule == nil, selectedLocation == nil else { return }
    selectedLocation = initialLocation
  }

  /// リマインダーを有効化した直後、過去時刻になっていれば撮影1時間前に設定し直す。
  private func syncReminderDefault() {
    guard hasReminder, reminderDate < .now else { return }
    reminderDate = startsAt.addingTimeInterval(-60 * 60)
  }

  /// 開始日時が終了日時を追い越したら、終了を開始の1時間後に合わせる。
  private func keepEndAfterStart(_ newStart: Date) {
    guard endsAt <= newStart else { return }
    endsAt = newStart.addingTimeInterval(60 * 60)
  }

  private func save() {
    guard let selectedLocation else { return }
    let trimmedMemo = memo.trimmingCharacters(in: .whitespaces)
    let newMemo = trimmedMemo.isEmpty ? nil : trimmedMemo
    let newTags = Array(selectedTags)
    let newReminderDate = hasReminder ? reminderDate : nil

    if let schedule {
      schedule.location = selectedLocation
      schedule.startsAt = startsAt
      schedule.endsAt = endsAt
      schedule.status = status
      schedule.category = category
      schedule.tags = newTags
      schedule.memo = newMemo
      schedule.reminderDate = newReminderDate
    } else {
      let newSchedule = Schedule(
        location: selectedLocation,
        startsAt: startsAt,
        endsAt: endsAt,
        status: status,
        category: category,
        tags: newTags,
        memo: newMemo,
        reminderDate: newReminderDate
      )
      modelContext.insert(newSchedule)
    }
    dismiss()
  }
}
