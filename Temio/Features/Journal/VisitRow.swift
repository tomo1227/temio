import SwiftData
import SwiftUI
import TemioCore

/// 訪問履歴の1件分の行。
struct VisitRow: View {
  let visit: Visit

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(visit.visitedAt, format: .dateTime.year().month().day())
          .font(TemioTypography.caption.weight(.bold))
        if let rating = visit.rating {
          ratingStars(rating)
        }
        Spacer()
        if let shootingTime = visit.shootingTime, !shootingTime.isEmpty {
          Text(shootingTime)
            .font(TemioTypography.caption)
            .foregroundStyle(.secondary)
        }
      }

      if let memo = visit.memo, !memo.isEmpty {
        Text(memo)
          .font(TemioTypography.caption)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }

      if let environment = visit.environment {
        environmentLine(environment)
      }

      if !visit.works.isEmpty {
        HStack(spacing: TemioTheme.Spacing.tight / 2) {
          ForEach(visit.works.prefix(3)) { photo in
            Group {
              if let assetIdentifier = photo.assetIdentifier {
                PhotoThumbnailView(assetIdentifier: assetIdentifier)
              } else if let url = photo.url {
                AsyncImage(url: url) { image in
                  image.resizable().scaledToFill()
                } placeholder: {
                  Rectangle().fill(.quaternary)
                }
              } else {
                Rectangle().fill(.quaternary)
              }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: TemioTheme.CornerRadius.chip / 2))
            .accessibilityLabel(photo.caption ?? "作例")
          }
          if visit.works.count > 3 {
            Text("+\(visit.works.count - 3)")
              .font(TemioTypography.caption)
              .foregroundStyle(.secondary)
          }
        }
      }
    }
    .contentShape(Rectangle())
  }

  private func ratingStars(_ rating: Int) -> some View {
    HStack(spacing: 1) {
      ForEach(1...5, id: \.self) { index in
        Image(systemName: index <= rating ? "star.fill" : "star")
          .font(.system(size: 9))
          .foregroundStyle(.yellow)
      }
    }
  }

  private func environmentLine(_ environment: EnvironmentalCondition) -> some View {
    HStack(spacing: TemioTheme.Spacing.tight / 2) {
      if let weather = environment.weatherSummary, !weather.isEmpty {
        Label(weather, systemImage: "cloud.sun")
      }
      if let blooming = environment.bloomingStatus, !blooming.isEmpty {
        Text("開花: \(blooming)")
      }
      if let foliage = environment.foliageStatus, !foliage.isEmpty {
        Text("紅葉: \(foliage)")
      }
    }
    .font(TemioTypography.caption)
    .foregroundStyle(.secondary)
  }
}
