import Foundation
import Testing

@testable import TemioCore

struct ShareIntakeTests {
  @Test
  func safariURLOnlyBecomesURLResult() {
    let result = ShareIntake.parse(["https://example.com/photos/spot"])

    guard case .url(let url, let title) = result else {
      Issue.record("URL 結果を期待したが \(result)")
      return
    }
    #expect(url == URL(string: "https://example.com/photos/spot"))
    #expect(title == nil)
  }

  @Test
  func instagramStyleShareTextExtractsURLAndTitle() {
    let result = ShareIntake.parse([
      "この場所最高だった「元乃隅稲成神社」 https://www.instagram.com/p/Cxyz123/ #撮影スポット"
    ])

    guard case .url(let url, let title) = result else {
      Issue.record("URL 結果を期待したが \(result)")
      return
    }
    #expect(url.host == "www.instagram.com")
    #expect(title == "この場所最高だった「元乃隅稲成神社」 #撮影スポット")
  }

  @Test
  func xStyleShareTextExtractsURL() {
    let result = ShareIntake.parse([
      "X でシェア: https://x.com/photographer/status/123456789"
    ])

    guard case .url(let url, let title) = result else {
      Issue.record("URL 結果を期待したが \(result)")
      return
    }
    #expect(url.host == "x.com")
    #expect(title == "X でシェア:")
  }

  @Test
  func textOnlyInputBecomesTextResult() {
    let result = ShareIntake.parse(["鎌倉の江ノ島で夕焼けを撮りたい"])

    #expect(result == .text("鎌倉の江ノ島で夕焼けを撮りたい"))
  }

  @Test
  func mixedAttachmentsPreferURL() throws {
    // URL を含む添付の本文がタイトル候補になる。
    let result = ShareIntake.parse(["ただのメモ", "https://example.com/spot リンク"])

    guard case .url(let url, let title) = result else {
      Issue.record("URL 結果を期待したが \(result)")
      return
    }
    let expectedURL = URL(string: "https://example.com/spot")
    #expect(url == expectedURL)
    // タイトル候補は添付群全体で最初に見つかった本文行。
    #expect(title == "ただのメモ")
  }

  @Test
  func multipleURLsAdoptTheFirst() {
    let result = ShareIntake.parse([
      "https://example.com/first 比較用 https://example.com/second"
    ])

    guard case .url(let url, let title) = result else {
      Issue.record("URL 結果を期待したが \(result)")
      return
    }
    #expect(url.absoluteString.hasPrefix("https://example.com/first"))
    #expect(title == "比較用 https://example.com/second".components(separatedBy: " ").first)
  }

  @Test
  func emptyInputIsUnknown() {
    #expect(ShareIntake.parse([]) == .unknown)
    #expect(ShareIntake.parse(["", "   "]) == .unknown)
  }

  @Test
  func malformedLinkTextIsKeptAsText() {
    // NSDataDetector は緩い文字列を URL と誤認することがあるため、
    // 日本語のみの文は URL にならないことを確認する。
    #expect(ShareIntake.parse(["桜 満開"]) == .text("桜 満開"))
  }

  @Test
  func whitespaceIsCollapsed() {
    let result = ShareIntake.parse(["  複数   の   空白   は  \n 折りたたむ "])

    #expect(result == .text("複数 の 空白 は 折りたたむ"))
  }
}
