import Foundation

/// 共有メニューから受け取った入力の解析結果。
public enum ShareIntakeResult: Equatable, Sendable {
  /// URL が含まれていた場合。title は取得できた場合のみ入る。
  case url(URL, title: String?)
  /// URL を含まないテキストのみだった場合。
  case text(String)
  /// URL もテキストも取り出せなかった場合。
  case unknown
}

/// SNS や Safari から共有されたテキストを解析し、URL と本文を取り出す。
///
/// Share Extension の NSItemProvider に依存しない純粋な解析処理として
/// TemioCore に置き、テスト可能にしている（要件 §7）。
public enum ShareIntake {
  /// 共有テキスト群から URL・本文・タイトル候補を解析する。
  ///
  /// 複数の添付があっても最初に見つかった URL を採用する。
  /// URL だけ・テキストだけの入力も正常系として扱う。
  public static func parse(_ inputs: [String]) -> ShareIntakeResult {
    var urls: [URL] = []
    var proseLines: [String] = []

    for input in inputs {
      let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmed.isEmpty else { continue }
      var workingLine = trimmed
      for url in extractURLs(from: trimmed) {
        urls.append(url)
        workingLine = workingLine.replacingOccurrences(of: url.absoluteString, with: " ")
      }
      let body =
        workingLine
        .components(separatedBy: .whitespacesAndNewlines)
        .filter { !$0.isEmpty }
        .joined(separator: " ")
      if !body.isEmpty {
        proseLines.append(body)
      }
    }

    guard let url = urls.first else {
      if let text = proseLines.first {
        return .text(text)
      }
      return .unknown
    }

    let title = proseLines.first
    return .url(url, title: title)
  }

  /// NSDataDetector で入力文字列から URL を抜き出す。
  private static func extractURLs(from text: String) -> [URL] {
    guard
      let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue)
    else { return [] }
    let range = NSRange(text.startIndex..., in: text)
    let results = detector.matches(in: text, range: range)
    return results.compactMap(\.url)
  }
}
