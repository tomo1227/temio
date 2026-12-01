import SwiftData
import SwiftUI
import TemioCore

/// 天文計算の対象地点。既定地点か、この日の予定・訪問が紐づくスポット。
@MainActor
private struct DayLocation {
  let latitude: Double
  let longitude: Double
  let name: String?
  let isDefault: Bool

  static let `default` = DayLocation(
    latitude: NaturalInfoModel.defaultLocation.latitude,
    longitude: NaturalInfoModel.defaultLocation.longitude,
    name: nil,
    isDefault: true
  )
}

/// 選択した日の予定・訪問詳細パネル（月表示の下部に表示）。
struct DayDetailPanel: View {
  let day: Date
  let filter: SpotFilter

  @Query(sort: \Schedule.startsAt) private var allSchedules: [Schedule]
  @Query(sort: \Visit.visitedAt) private var allVisits: [Visit]
  @State private var isShowingScheduleForm = false
  @State private var isShowingVisitForm = false
  @State private var naturalInfo = NaturalInfo.empty(
    locationName: nil, isDefaultLocation: true
  )
  /// 日付をまたいで再利用するため保持する（NaturalInfoModel が日別の結果をキャッシュする）。
  @State private var naturalInfoModel: NaturalInfoModel?
  @Environment(\.astronomyService) private var astronomyService
  @Environment(\.weatherService) private var weatherService

  private var calendar: Calendar { Calendar.current }

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
      HStack {
        Text(day, format: .dateTime.month().day().weekday())
          .font(TemioTypography.heading)
        Spacer()
        Button {
          isShowingScheduleForm = true
        } label: {
          Image(systemName: "calendar.badge.plus")
        }
        .accessibilityLabel("撮影予定を追加")

        Button {
          isShowingVisitForm = true
        } label: {
          Image(systemName: "camera.badge.ellipsis")
        }
        .accessibilityLabel("訪問記録を追加")
      }

      if schedules.isEmpty && visits.isEmpty {
        Text("この日の予定・訪問はありません")
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
          .frame(maxWidth: .infinity, alignment: .center)
          .padding(.vertical, TemioTheme.Spacing.tight)
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight / 2) {
            ForEach(schedules) { schedule in
              ScheduleRow(schedule: schedule)
              Divider()
            }
            ForEach(visits) { visit in
              VisitRow(visit: visit)
              Divider()
            }
          }
        }
        .frame(maxHeight: 180)
      }

      Divider()
      NaturalInfoSection(info: naturalInfo)
    }
    .padding(TemioTheme.Spacing.edge)
    .background(.bar)
    .clipShape(
      UnevenRoundedRectangle(
        topLeadingRadius: TemioTheme.CornerRadius.sheet,
        topTrailingRadius: TemioTheme.CornerRadius.sheet)
    )
    .sheet(isPresented: $isShowingScheduleForm) {
      NavigationStack {
        ScheduleFormView(schedule: nil, initialDate: day)
      }
      .presentationDetents([.large])
    }
    .sheet(isPresented: $isShowingVisitForm) {
      NavigationStack {
        VisitFormView(visit: nil, initialDate: day)
      }
      .presentationDetents([.large])
    }
    .task(id: day) {
      await loadNaturalInfo()
    }
  }

  private func loadNaturalInfo() async {
    let target = dayLocation
    let model: NaturalInfoModel
    if let naturalInfoModel {
      model = naturalInfoModel
    } else {
      model = NaturalInfoModel(
        initialInfo: naturalInfo,
        astronomyService: astronomyService,
        weatherService: weatherService,
        calendar: calendar
      )
      naturalInfoModel = model
    }
    await model.load(
      day: day,
      latitude: target.latitude,
      longitude: target.longitude,
      locationName: target.name,
      isDefaultLocation: target.isDefault
    )
    naturalInfo = model.info
  }

  /// この日の予定・訪問から計算対象地点を決める。なければ既定地点（東京）。
  private var dayLocation: DayLocation {
    if let location = schedules.first?.location ?? visits.first?.location {
      return .init(
        latitude: location.latitude,
        longitude: location.longitude,
        name: location.name,
        isDefault: false
      )
    }
    return .default
  }

  private var dayInterval: DateInterval? {
    calendar.dateInterval(of: .day, for: day)
  }

  private var schedules: [Schedule] {
    guard let dayInterval else { return [] }
    return allSchedules.filter { schedule in
      schedule.startsAt < dayInterval.end && schedule.endsAt > dayInterval.start
        && filter.matchesTimeOfDay(of: schedule.location)
    }
  }

  private var visits: [Visit] {
    return allVisits.filter { visit in
      guard calendar.isDate(visit.visitedAt, inSameDayAs: day) else { return false }
      return filter.matches(visit.location)
    }
  }
}
