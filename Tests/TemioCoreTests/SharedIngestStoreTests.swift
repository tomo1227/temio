import Foundation
import Testing

@testable import TemioCore

struct SharedIngestStoreTests {
  /// テスト間の干渉を避けるため、テストごとに独立した一時ファイル URL を作る。
  private func makeStoreURL() -> URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("temio-ingest-test-\(UUID().uuidString).json")
  }

  @Test
  func appendThenDrainReturnsEntriesAndRemovesFile() {
    let url = makeStoreURL()
    let first = SharedIngestEntry(
      rawText: "https://example.com/photos/spot",
      capturedAt: Date(timeIntervalSince1970: 1_760_000_000))
    let second = SharedIngestEntry(
      rawText: "鎌倉の江ノ島で夕焼けを撮りたい",
      capturedAt: Date(timeIntervalSince1970: 1_760_000_100))

    // 複数回の append が 1 つのファイルに追記される。
    SharedIngestStore.append(entries: [first], to: url)
    SharedIngestStore.append(entries: [second], to: url)

    let drained = SharedIngestStore.drain(url: url)

    #expect(drained == [first, second])
    // drain 後はファイルが削除され、2 回目の drain は空になる。
    #expect(!FileManager.default.fileExists(atPath: url.path))
    #expect(SharedIngestStore.drain(url: url).isEmpty)
  }

  @Test
  func drainOnMissingFileReturnsEmpty() {
    #expect(SharedIngestStore.drain(url: makeStoreURL()).isEmpty)
  }

  @Test
  func emptyAppendDoesNotCreateFile() {
    let url = makeStoreURL()
    SharedIngestStore.append(entries: [], to: url)

    #expect(!FileManager.default.fileExists(atPath: url.path))
    #expect(SharedIngestStore.drain(url: url).isEmpty)
  }
}
