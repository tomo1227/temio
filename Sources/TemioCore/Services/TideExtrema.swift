import Foundation

/// 海しる API の 1 分刻み潮位から満潮 / 干潮イベントを抽出する純粋関数群。
///
/// 海しるの潮位曲線は干潮から満潮へ緩やかにつながるため、単純な隣接比較では
/// 「のっぺりした高原」の端を極値として誤検出する。そこで:
/// 1. 隣接比較とデータ端の判定で極小・極大の候補を列挙する（平坦区間は先頭）
/// 2. 各候補のプロミネンス（周囲の地形に対する高低差）を計算し、しきい値以下を除外する
/// 3. 同種イベントが最小間隔（2 時間）より近く出た場合は深い方を残す
public enum TideExtrema {
  /// 潮位配列からイベント（時分 + 種別 + 潮位）を抽出する。
  ///
  /// - Parameter levels: 1 分刻みの潮位（cm）。要素数は任意（海しるなら通常 1440）。
  public static func extract(from levels: [Int]) -> [Event] {
    guard levels.count >= 3 else { return [] }
    let candidates = extremaCandidates(in: levels)
    let prominent = candidates.filter { prominence(of: $0, in: levels) > minProminence }
    return mergeBySeparation(prominent)
  }

  /// 最小プロミネンス（cm）。
  static let minProminence = 10

  /// 同種イベント間の最小間隔（分）。
  static let minSeparationMinutes = 120

  /// 抽出結果の 1 イベント。
  public struct Event: Equatable, Sendable {
    public let kind: TideEventKind
    public let minute: Int
    public let level: Int
  }

  /// 隣接比較で極大 / 極小の候補を列挙する。平坦区間（高原・谷）は先頭を候補にする。
  static func extremaCandidates(in levels: [Int]) -> [Event] {
    var result: [Event] = []
    let count = levels.count
    guard count >= 3 else { return [] }

    // 内部区間: 隣接比較による極大 / 極小候補
    for i in 1..<(count - 1) {
      let prev = levels[i - 1]
      let current = levels[i]
      let next = levels[i + 1]
      if current > prev && current >= next {
        result.append(Event(kind: .high, minute: i, level: current))
      } else if current < prev && current <= next {
        result.append(Event(kind: .low, minute: i, level: current))
      }
    }

    // 端部: データ端が直接上昇 / 下降に接する場合も候補とする
    if count >= 2 {
      let first = levels[0]
      if first < levels[1] {
        result.append(Event(kind: .low, minute: 0, level: first))
      }
      let last = levels[count - 1]
      if last < levels[count - 2] {
        result.append(Event(kind: .low, minute: count - 1, level: last))
      }
    }
    return result
  }

  /// 候補のプロミネンス（cm）。地形学の定義に合わせ、候補を取り囲む周囲の地形との
  /// 高低差を左右それぞれで求め、小さい方を返す。
  /// 満潮候補は候補より高い地点に当たるまでの最大低下量、干潮候補は候補より
  /// 低い地点に当たるまでの最大上振れ。配列端に当たった場合は端までの差。
  static func prominence(of candidate: Event, in levels: [Int]) -> Int {
    let target = candidate.level
    switch candidate.kind {
    case .high:
      var leftMin = target
      for i in stride(from: candidate.minute - 1, through: 0, by: -1) {
        if levels[i] > target { break }
        leftMin = min(leftMin, levels[i])
      }
      var rightMin = target
      for i in (candidate.minute + 1)..<levels.count {
        if levels[i] > target { break }
        rightMin = min(rightMin, levels[i])
      }
      return min(target - leftMin, target - rightMin)
    case .low:
      var leftMax = target
      for i in stride(from: candidate.minute - 1, through: 0, by: -1) {
        if levels[i] < target { break }
        leftMax = max(leftMax, levels[i])
      }
      var rightMax = target
      for i in (candidate.minute + 1)..<levels.count {
        if levels[i] < target { break }
        rightMax = max(rightMax, levels[i])
      }
      return min(leftMax - target, rightMax - target)
    }
  }

  /// 同種イベントが最小間隔より近い場合、潮位が深い（高い）方を残して統合する。
  /// 種別ごとに時系列で畳み込むため、異種イベントを挟んでも同種同士は統合対象になる。
  static func mergeBySeparation(_ events: [Event]) -> [Event] {
    var merged: [Event] = []
    for kind in TideEventKind.allCases {
      var kept: [Event] = []
      for event in events where event.kind == kind {
        if let last = kept.last, event.minute - last.minute < minSeparationMinutes {
          let keepNew =
            (kind == .high && event.level >= last.level)
            || (kind == .low && event.level <= last.level)
          if keepNew { kept[kept.count - 1] = event }
        } else {
          kept.append(event)
        }
      }
      merged.append(contentsOf: kept)
    }
    return merged.sorted { $0.minute < $1.minute }
  }
}
