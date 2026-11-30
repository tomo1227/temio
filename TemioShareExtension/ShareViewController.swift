import SwiftUI
import TemioCore
import UIKit
import UniformTypeIdentifiers

/// 共有シートの受け皿。URL とテキストを App Group 経由で本アプリへ渡す。
@objc(ShareViewController)
final class ShareViewController: UIViewController {
  override func viewDidLoad() {
    super.viewDidLoad()

    Task { @MainActor in
      await ingest()
      extensionContext?.completeRequest(returningItems: nil)
    }
  }

  private func ingest() async {
    guard let item = extensionContext?.inputItems.compactMap({ $0 as? NSExtensionItem }).first
    else { return }
    let attachments = item.attachments ?? []
    var texts: [String] = []

    for attachment in attachments {
      if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
        if let url = await loadURL(from: attachment) {
          texts.append(url.absoluteString)
        } else if let text = await loadText(from: attachment) {
          // URL と宣言されていても文字列で渡してくるアプリがあるためフォールバックする。
          texts.append(text)
        }
      } else if attachment.hasItemConformingToTypeIdentifier(
        UTType.plainText.identifier),
        let text = await loadText(from: attachment)
      {
        texts.append(text)
      }
    }

    guard !texts.isEmpty else {
      extensionContext?.cancelRequest(
        withError: NSError(
          domain: "com.tomo1227.Temio.share",
          code: 1,
          userInfo: [NSLocalizedDescriptionKey: "共有できる URL またはテキストがありません"]))
      return
    }

    SharedIngestStore.append(entries: texts.map { SharedIngestEntry(rawText: $0) })
  }

  /// 非推奨の loadItem の代わりに loadObject(ofClass:) で URL を読み込む。
  private func loadURL(from provider: NSItemProvider) async -> URL? {
    guard provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) else { return nil }
    return await withCheckedContinuation { continuation in
      _ = provider.loadObject(ofClass: URL.self) { (object: URL?, _: (any Error)?) in
        continuation.resume(returning: object)
      }
    }
  }

  /// 非推奨の loadItem の代わりに loadObject(ofClass:) でテキストを読み込む。
  private func loadText(from provider: NSItemProvider) async -> String? {
    guard provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) else {
      return nil
    }
    return await withCheckedContinuation { continuation in
      _ = provider.loadObject(ofClass: String.self) { (object: String?, _: (any Error)?) in
        continuation.resume(returning: object)
      }
    }
  }
}
