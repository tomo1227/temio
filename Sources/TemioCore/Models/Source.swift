import Foundation
import SwiftData

/// SNS / Web から共有された情報の共有元。location が nil のものは Inbox（未整理）扱い。
@Model
public final class Source {
  public var url: URL
  public var title: String?
  public var excerpt: String?
  public var previewImageURL: URL?
  public var capturedAt: Date

  /// nil = Inbox 未整理。
  public var location: Location?

  public init(
    url: URL,
    title: String? = nil,
    excerpt: String? = nil,
    previewImageURL: URL? = nil,
    capturedAt: Date = Date(),
    location: Location? = nil
  ) {
    self.url = url
    self.title = title
    self.excerpt = excerpt
    self.previewImageURL = previewImageURL
    self.capturedAt = capturedAt
    self.location = location
  }
}
