#if canImport(UIKit)
  import Photos
  import SwiftUI
  import TemioCore
  import UIKit

  /// PHAsset の localIdentifier からサムネイルを描画するビュー。
  ///
  /// 写真ライブラリの asset を非同期に読み込み、見つからない場合は
  /// プレースホルダーを表示する。
  struct PhotoThumbnailView: View {
    let assetIdentifier: String

    @State private var image: UIImage?

    var body: some View {
      Group {
        if let image {
          Image(uiImage: image)
            .resizable()
            .scaledToFill()
        } else {
          Rectangle()
            .fill(.quaternary)
            .overlay {
              Image(systemName: "photo")
                .foregroundStyle(.secondary)
            }
        }
      }
      .clipped()
      .task(id: assetIdentifier) {
        loadImage()
      }
    }

    private func loadImage() {
      guard
        let asset = PHAsset.fetchAssets(
          withLocalIdentifiers: [assetIdentifier], options: nil
        ).firstObject
      else { return }
      let options = PHImageRequestOptions()
      options.deliveryMode = .highQualityFormat
      options.resizeMode = .fast
      options.isNetworkAccessAllowed = false
      PHImageManager.default().requestImage(
        for: asset,
        targetSize: CGSize(width: 240, height: 240),
        contentMode: .aspectFill,
        options: options
      ) { loaded, _ in
        Task { @MainActor in
          image = loaded
        }
      }
    }
  }
#else
  import SwiftUI

  /// macOS ビルド用のプレースホルダー。PHAsset は iOS 限定のため
  /// 実際のサムネイル読み込みは行わない。
  struct PhotoThumbnailView: View {
    let assetIdentifier: String

    var body: some View {
      Rectangle()
        .fill(.quaternary)
        .overlay {
          Image(systemName: "photo")
            .foregroundStyle(.secondary)
        }
    }
  }
#endif
