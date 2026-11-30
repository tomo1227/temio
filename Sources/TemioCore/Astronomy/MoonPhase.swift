import Foundation

/// 月相の種別。
public enum MoonPhase: String, CaseIterable, Sendable, Identifiable {
  case newMoon
  case waxingCrescent
  case firstQuarter
  case waxingGibbous
  case fullMoon
  case waningGibbous
  case lastQuarter
  case waningCrescent

  public var id: String { rawValue }

  /// 黄経差（度）から月相を判定する。
  public init(elongation: Double) {
    let e = AstroMath.normalized(elongation)
    switch e {
    case ..<22.5, 337.5...:
      self = .newMoon
    case ..<67.5:
      self = .waxingCrescent
    case ..<112.5:
      self = .firstQuarter
    case ..<157.5:
      self = .waxingGibbous
    case ..<202.5:
      self = .fullMoon
    case ..<247.5:
      self = .waningGibbous
    case ..<292.5:
      self = .lastQuarter
    default:
      self = .waningCrescent
    }
  }

  /// 日本語の月相名。
  public var japaneseName: String {
    switch self {
    case .newMoon: "新月"
    case .waxingCrescent: "三日月"
    case .firstQuarter: "上弦の月"
    case .waxingGibbous: "十三夜月"
    case .fullMoon: "満月"
    case .waningGibbous: "寝待月"
    case .lastQuarter: "下弦の月"
    case .waningCrescent: "有明月"
    }
  }

  /// SF Symbols の月相アイコン名。
  public var symbolName: String {
    switch self {
    case .newMoon: "moonphase.new.moon"
    case .waxingCrescent: "moonphase.waxing.crescent"
    case .firstQuarter: "moonphase.first.quarter"
    case .waxingGibbous: "moonphase.waxing.gibbous"
    case .fullMoon: "moonphase.full.moon"
    case .waningGibbous: "moonphase.waning.gibbous"
    case .lastQuarter: "moonphase.last.quarter"
    case .waningCrescent: "moonphase.waning.crescent"
    }
  }
}
