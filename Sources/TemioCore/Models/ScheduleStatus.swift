import Foundation
import SwiftData

/// 撮影予定のステータス。
public enum ScheduleStatus: String, Codable, CaseIterable, Identifiable, Sendable {
  case wantToGo
  case planned
  case completed
  case canceled

  public var id: String { rawValue }
}
