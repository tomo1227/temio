import Foundation
import SwiftData

/// 写真参照。画像データは持たず、写真ライブラリの PHAsset か URL で参照する。
@Model
public final class Photo {
  public var kind: PhotoKind
  /// PHAsset の localIdentifier（自分の写真 / 作例）。
  public var assetIdentifier: String?
  /// 参考画像の URL。
  public var url: URL?
  public var caption: String?

  public var location: Location?
  public var visit: Visit?

  public init(
    kind: PhotoKind,
    assetIdentifier: String? = nil,
    url: URL? = nil,
    caption: String? = nil,
    location: Location? = nil,
    visit: Visit? = nil
  ) {
    self.kind = kind
    self.assetIdentifier = assetIdentifier
    self.url = url
    self.caption = caption
    self.location = location
    self.visit = visit
  }
}

/// 写真の種別。
public enum PhotoKind: String, Codable, CaseIterable, Identifiable {
  /// 参考画像。
  case reference
  /// 自分で撮影した写真。
  case own
  /// 作例。
  case work

  public var id: String { rawValue }
}
