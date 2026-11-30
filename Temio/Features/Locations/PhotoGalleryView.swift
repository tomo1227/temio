import Photos
import SwiftUI
import TemioCore

/// スポットに紐付いた写真をグリッド表示するセクション。
///
/// 自分の写真（PHAsset）と参考画像（URL）を区別して表示する。
struct PhotoGalleryView: View {
  let photos: [Photo]

  private var photoAssets: [Photo] {
    photos.filter { $0.assetIdentifier != nil }
  }

  private var referencePhotos: [Photo] {
    photos.filter { $0.url != nil }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: TemioTheme.Spacing.tight) {
      if !photoAssets.isEmpty {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: TemioTheme.Spacing.tight / 2) {
            ForEach(photoAssets) { photo in
              if let assetIdentifier = photo.assetIdentifier {
                PhotoThumbnailView(assetIdentifier: assetIdentifier)
                  .frame(width: 96, height: 96)
                  .clipShape(RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip))
                  .accessibilityLabel(photo.caption ?? "撮影写真")
              }
            }
          }
        }
      }
      if !referencePhotos.isEmpty {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: TemioTheme.Spacing.tight / 2) {
            ForEach(referencePhotos) { photo in
              AsyncImage(url: photo.url) { phase in
                switch phase {
                case .success(let image):
                  image
                    .resizable()
                    .scaledToFill()
                case .empty:
                  ZStack {
                    Rectangle().fill(.quaternary)
                    ProgressView()
                  }
                case .failure:
                  ZStack {
                    Rectangle().fill(.quaternary)
                    Image(systemName: "wifi.exclamationmark")
                      .foregroundStyle(.secondary)
                  }
                @unknown default:
                  EmptyView()
                }
              }
              .frame(width: 96, height: 96)
              .clipShape(RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip))
              .accessibilityLabel(photo.caption ?? "参考画像")
            }
          }
        }
      }
    }
  }
}
