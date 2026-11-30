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
      if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier),
        let url = try? await attachment.loadItem(forTypeIdentifier: UTType.url.identifier)
      {
        if let url = url as? URL {
          texts.append(url.absoluteString)
        } else if let string = url as? String {
          texts.append(string)
        }
      } else if attachment.hasItemConformingToTypeIdentifier(
        UTType.plainText.identifier),
        let text = try? await attachment.loadItem(
          forTypeIdentifier: UTType.plainText.identifier) as? String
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
}
