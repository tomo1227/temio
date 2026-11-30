import Foundation

/// 潮汐予測のサービス境界。UI とデータ提供元（海しる API）を分離する。
public protocol TideService: Sendable {
  /// 指定地点・指定日の潮汐イベント（満潮 / 干潮）を返す。
  /// 予測地点が未設定・API キー未設定など取得できない場合は空配列を返す。
  func tideEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [TideEvent]
}

/// 海しる API（海上保安庁海洋情報研究センター / MSIL）による TideService 実装。
///
/// - API キーはユーザー各自が取得して設定画面から入力する（ソースに埋め込まない）。
/// - 1 リクエストで 1 地点・1 日分の 1 分刻み潮位を取得し、高原（プラトー）を
///   考慮した極値抽出で満潮 / 干潮イベントへ変換する。
public struct MsilTideService: TideService, @unchecked Sendable {
  /// 海しる API のベース URL。
  static let baseURL = URL(string: "https://api.msil.go.jp/tide-prediction/v3/data")!

  /// 出典明記義務（海上保安庁の利用規約）。UI で潮汐表示時に必ず添付する。
  public static let attribution =
    "海しるAPIを利用して取得した情報をもとに作成しているが、サービスの内容は海上保安庁によって保証されたものではない"

  /// 極値抽出の最小プロミネンス（cm）。小さな揺らぎを無視する。
  static let minProminenceCentimeters = 10

  /// 極値同士の最小間隔（秒）。2 時間以内の重複ピークを統合する。
  static let minEventSeparation: TimeInterval = 2 * 60 * 60

  private let apiKey: String

  /// - Parameter apiKey: 海しる API のサブスクリプションキー。未設定（空）なら取得せず空配列。
  public init(apiKey: String) {
    self.apiKey = apiKey
  }

  public func tideEvents(
    latitude: Double, longitude: Double, dayStart: Date, calendar: Calendar
  ) async throws -> [TideEvent] {
    guard !apiKey.isEmpty else { return [] }
    guard let station = try await nearestStation(latitude: latitude, longitude: longitude) else {
      return []
    }
    // 海しるの date パラメータは JST 暦日。分オフセットも JST 0 時基準で返す。
    var jst = calendar
    jst.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    let day = jst.startOfDay(for: dayStart)
    let levels = try await fetchMinuteLevels(station: station, dayStart: day)
    return TideExtrema.extract(from: levels).map {
      TideEvent(
        kind: $0.kind,
        time: day.addingTimeInterval(Double($0.minute) * 60),
        levelCentimeters: Double($0.level)
      )
    }
  }

  /// 緯度経度から最寄りの予測地点コードを決める。
  ///
  /// 海しる v3 には地点検索エンドポイントがなく、地点コード一覧も API から取得できない。
  /// MVP では主要地点の固定テーブルから直線距離最小の地点を選ぶ。テーブルは将来拡張する。
  func nearestStation(latitude: Double, longitude: Double) async throws -> TideStation? {
    TideStation.nearest(to: GeoPoint(latitude: latitude, longitude: longitude))
  }

  /// 海しる v3 から 1 日分の 1 分刻み潮位（cm）を取得する。
  ///
  /// レスポンス: { time, stationCode, interval: 60（秒）, tide: [Int]（1440 要素） }
  func fetchMinuteLevels(station: TideStation, dayStart: Date) async throws -> [Int] {
    var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false)!
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyyMMdd"
    formatter.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    components.queryItems = [
      URLQueryItem(name: "stationCode", value: station.code),
      URLQueryItem(name: "date", value: formatter.string(from: dayStart)),
    ]
    var request = URLRequest(url: components.url!)
    request.setValue(apiKey, forHTTPHeaderField: "Ocp-Apim-Subscription-Key")

    let (data, response) = try await URLSession.shared.data(for: request)
    guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
      throw TideServiceError.requestFailed
    }
    return try JSONDecoder().decode(MsilTideResponse.self, from: data).tide
  }
}

/// TideService のエラー。
public enum TideServiceError: Error, Equatable, Sendable {
  case requestFailed
}

/// 海しる API のレスポンス形式。
struct MsilTideResponse: Decodable {
  let time: String
  let stationCode: String
  let interval: Int
  let tide: [Int]
}
