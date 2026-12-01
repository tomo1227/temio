/// 撮影に向く時間帯の目安。具体的な時刻や撮影予定とは独立している。
public enum SpotTimeOfDay: String, CaseIterable, Identifiable, Sendable {
  case earlyMorning
  case morning
  case daytime
  case evening
  case night
  case lateNight

  public var id: String { rawValue }
}
