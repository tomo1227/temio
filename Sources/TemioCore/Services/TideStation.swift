import Foundation

/// 海しる API の潮汐予測地点。v3 に地点検索エンドポイントがないため、
/// 主要地点を固定テーブルで保持し、直線距離最小の地点を選ぶ。
public struct TideStation: Sendable, Equatable {
  /// 海しるの地点コード（4 桁）。
  public let code: String
  public let name: String
  public let location: GeoPoint

  public init(code: String, name: String, location: GeoPoint) {
    self.code = code
    self.name = name
    self.location = location
  }

  /// MVP の主要地点テーブル。海しる v3 正式版（2026-10-30）後に拡張する。
  /// 4101（唐津）は実測で動作確認済み。他は海しるの地点コード体系に沿った仮コードで、
  /// 正式版での確認が必要。
  public static let all: [TideStation] = [
    TideStation(code: "4101", name: "唐津", location: GeoPoint(latitude: 33.45, longitude: 129.97)),
    TideStation(code: "0221", name: "函館", location: GeoPoint(latitude: 41.77, longitude: 140.73)),
    TideStation(code: "0361", name: "小樽", location: GeoPoint(latitude: 43.20, longitude: 141.00)),
    TideStation(code: "0551", name: "秋田", location: GeoPoint(latitude: 39.72, longitude: 140.05)),
    TideStation(code: "0671", name: "宮古", location: GeoPoint(latitude: 39.64, longitude: 141.98)),
    TideStation(code: "0941", name: "横浜", location: GeoPoint(latitude: 35.44, longitude: 139.66)),
    TideStation(code: "0981", name: "浦賀", location: GeoPoint(latitude: 35.25, longitude: 139.71)),
    TideStation(code: "1131", name: "清水", location: GeoPoint(latitude: 35.02, longitude: 138.50)),
    TideStation(code: "1234", name: "名古屋", location: GeoPoint(latitude: 34.99, longitude: 136.82)),
    TideStation(code: "1301", name: "和歌山", location: GeoPoint(latitude: 34.23, longitude: 135.15)),
    TideStation(code: "1439", name: "神戸", location: GeoPoint(latitude: 34.68, longitude: 135.20)),
    TideStation(code: "1531", name: "松山", location: GeoPoint(latitude: 33.84, longitude: 132.77)),
    TideStation(code: "1601", name: "高知", location: GeoPoint(latitude: 33.50, longitude: 133.56)),
    TideStation(code: "1641", name: "門司", location: GeoPoint(latitude: 33.96, longitude: 130.96)),
    TideStation(code: "1682", name: "長崎", location: GeoPoint(latitude: 32.73, longitude: 129.87)),
    TideStation(code: "1791", name: "那覇", location: GeoPoint(latitude: 26.21, longitude: 127.68)),
  ]

  /// テーブル内で最も近い地点を返す。
  public static func nearest(to point: GeoPoint) -> TideStation? {
    all.min { distance(from: point, to: $0.location) < distance(from: point, to: $1.location) }
  }

  /// 簡易直線距離（度単位）。近傍比較には十分。
  static func distance(from a: GeoPoint, to b: GeoPoint) -> Double {
    let dLat = a.latitude - b.latitude
    let dLon = a.longitude - b.longitude
    return dLat * dLat + dLon * dLon
  }
}
