import Foundation

/// App Group 経由で共有される取り込みエントリの基盤型。
///
/// Share Extension（JSON 保存）と本アプリ（起動時取り込み）の
/// 両方から参照されるため TemioCore に置く。
public struct SharedIngestEntry: Codable, Equatable, Sendable {
  public var rawText: String
  public var capturedAt: Date

  public init(rawText: String, capturedAt: Date = Date()) {
    self.rawText = rawText
    self.capturedAt = capturedAt
  }
}

/// App Group コンテナへの共有情報の一時保存と取り込みを担うストア。
///
/// エントリは JSON ファイルに追記し、本アプリが起動時に読み取って
/// Inbox（location == nil の Source）へ昇格したあと削除する。
public enum SharedIngestStore {
  /// Xcode のプレビューやテストで App Group が使えない環境向けのフォールバック。
  static let fallbackURL = FileManager.default.temporaryDirectory
    .appendingPathComponent("temio-shared-ingest.json")

  /// App Group コンテナ内の保存先。
  public static func storeURL(groupID: String = "group.com.tomo1227.Temio.shared") -> URL {
    guard
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: groupID)
    else {
      return fallbackURL
    }
    return container.appendingPathComponent("shared-ingest.json")
  }

  /// エントリを追記する。Share Extension 側から呼ぶ。
  public static func append(
    entries: [SharedIngestEntry], groupID: String = "group.com.tomo1227.Temio.shared"
  ) {
    append(entries: entries, to: storeURL(groupID: groupID))
  }

  /// 指定 URL へエントリを追記する。entitlement なしで App Group を使えないテスト環境向け。
  static func append(entries: [SharedIngestEntry], to url: URL) {
    guard !entries.isEmpty else { return }
    var existing = load(url: url)
    existing.append(contentsOf: entries)
    save(existing, url: url)
  }

  /// 保存済みエントリを読み取り、コンテナから削除する。本アプリ起動時に呼ぶ。
  public static func drain(groupID: String = "group.com.tomo1227.Temio.shared")
    -> [SharedIngestEntry]
  {
    drain(url: storeURL(groupID: groupID))
  }

  /// 指定 URL のエントリを読み取り、ファイルを削除する。entitlement なしのテスト環境向け。
  static func drain(url: URL) -> [SharedIngestEntry] {
    let entries = load(url: url)
    guard !entries.isEmpty else { return [] }
    try? FileManager.default.removeItem(at: url)
    return entries
  }

  private static func load(url: URL) -> [SharedIngestEntry] {
    guard let data = try? Data(contentsOf: url) else { return [] }
    return (try? JSONDecoder().decode([SharedIngestEntry].self, from: data)) ?? []
  }

  private static func save(_ entries: [SharedIngestEntry], url: URL) {
    guard
      let data = try? JSONEncoder().encode(entries)
    else { return }
    try? data.write(to: url, options: [.atomic])
  }
}
