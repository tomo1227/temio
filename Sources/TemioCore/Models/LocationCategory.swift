import Foundation
import SwiftData

/// 撮影スポットの分類。
public enum LocationCategory: String, Codable, CaseIterable, Identifiable, Sendable {
  case natureLandscape
  case astrophotography
  case flowersPlants
  case seaWater
  case architectureCityscape
  case wildlife
  case other

  public var id: String { rawValue }
}
