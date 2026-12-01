# Temio アーキテクチャと実装計画

> Discover. Record. Plan. Photograph.
> フォトグラファー向け撮影計画・ロケーション管理アプリの設計文書（Spec §8 の成果物）。

## 1. 要件分析

Spec の機能をデータ・サービス要件に分解した結果。

| 機能 | 本質的な要件 |
| --- | --- |
| 3.1 スポット管理 | Location を Visit / Schedule から独立させ、複数年の履歴・予定を紐付ける |
| 3.2 共有登録 | Share Extension → App Group 経由で URL / テキストを Inbox 化。取得できる情報に差がある前提の設計 |
| 3.3 訪問記録 | Visit に環境スナップショット（天候・月齢・潮汐・開花/紅葉状況）を保存。複数年比較が主目的 |
| 3.4 撮影予定 | Schedule（ステータス: 行きたい / 予定 / 完了 / キャンセル）。完了しても Location / Visit は消さない |
| 3.5 カレンダー | 日付単位で自然情報（天気・月・太陽・潮汐）と予定・履歴を合流表示。月 / 週 / 年 / リスト |
| 3.6 自然環境情報 | 月齢・月相・出没・golden/blue hour・天気・潮汐。天文は計算、天気は WeatherKit、潮汐は外部データ |
| 3.7 地図 | MapKit を第一級画面に。フィルタリングはカレンダーと共通ロジック |
| 3.8 Pro / Google Maps | 地図プロバイダーをドメインから分離。StoreKit 2 で権限管理、コスト監視 |
| 3.9 カテゴリ・タグ | カテゴリは固定 7 種、タグは自由作成。AND/OR フィルタを Map / Calendar / Discover / Journal で共通化 |
| 3.10 検索・Inbox | スポット名 / 住所 / カテゴリ / タグ / メモ / 共有元 URL を横断検索。Inbox → スポット昇格 |

### 現行スキャフォールドとの差分（実装時に修正）

- `ScheduleStatus` は `planned / confirmed / completed / canceled` だが、Spec は **行きたい（wantToGo）** が先頭。`confirmed` → `wantToGo` に修正する。
- `Visit` に 写真・作例・撮影時間・開花/紅葉状況 が未実装。
- `Schedule` に カテゴリ・タグ・リマインダー が未実装。
- `EnvironmentalCondition` に 雲量・風速・降水確率・月照度・潮汐イベント配列 が未実装。
- `Source`（共有元）/ `Photo` / `WeatherForecast` / `TidePrediction` の各モデルが未作成。
- 現状は macOS 実行可能ターゲット（TemioDesktop）構成。Spec は iPhone 専用のため xcodeproj ベースの iOS アプリ構成へ移行する（§4）。

## 2. 技術的リスクと外部 API 依存

| # | リスク / 依存 | 内容 | 対策 |
| --- | --- | --- | --- |
| R1 | **潮汐データ** | 海上保安庁「海しる」API v3 が第一候補。無料だが要ユーザー登録 + サブスクリプションキー。1 リクエスト 1000 レコード / 64MB 上限。v2 潮汐推算は 2026 年 5 月末に提供終了。**出典明記義務あり**（「海しるAPIを利用して取得した情報をもとに作成しているが、サービスの内容は海上保安庁によって保証されたものではない」） | TideService protocol の背後に隠蔽。キーは設定画面でユーザーに入力させる or アプリ配布キーは Info.plist（Xcode 手動管理）。オフライン調和計算は海上保安庁の調和定数が手元にないため不採用 |
| R2 | **WeatherKit 枠** | 無料 50 万コール/月（メンバーシップ単位）。繰越なし。超過は上位プラン（月 5M / $249.99〜） | 取得結果を SwiftData に TTL キャッシュ（例: 3 時間）。画面を開いた地点・日付だけ取得。バッチ取得（複数日一括）を優先 |
| R3 | **天文計算の精度** | WeatherKit に golden/blue hour は無い。自前計算が必要（太陽高度 −4°〜+6° が golden、−6°〜−4° が blue の目安） | TemioCore 内に `Astronomy` モジュールを新規実装（Meeus の公式に基づくアルゴリズム）。既知地点・日時の公開値と突き合わせて検証テストを書く |
| R4 | **SNS 取得の制約** | Instagram / Threads / X の投稿内容・画像は規約・技術面から取得保証がない | Share Extension は **URL / テキストの受け取りのみを保証**。タイトル・プレビューは取得できたら保存、できなければ空のまま Inbox 化して手動補完 UI を提供 |
| R5 | **Share Extension のデータ共有** | Extension からアプリのコンテナへ直接アクセス不可 | App Group（`group.app.temio.shared`）+ 共有 UserDefaults / コンテナディレクトリで受け渡し。起動時に Ingest して Inbox へ |
| R6 | **Google Maps のコスト** | 2025 年 3 月〜の価格体系変更（$200 クレジット廃止、SKU 単位の月間無料枠。Map Tiles 等 Essentials で 10 万コール/月無料）。Pro 提供側にコストが直結 | Pro ユーザーの利用量をクライアント側でカウントし、上限接近で通知。API キーは Xcode の xcconfig（リポジトリ外）で管理、ハードコード禁止 |
| R7 | **SwiftData + CloudKit の制約** | CloudKit 同期では #Unique（ユニーク制約）が使えず、リレーションは optional / default 値が推奨。現行モデルは非 optional リレーション + #Unique | MVP はローカル前提で現行のままとし、Phase 7 で同期用マイグレーションを実施。Phase 7 までにモデルを optional 化 + 重複検出ロジックへ移行する計画を明記 |
| R8 | **App ターゲットの構成** | Share Extension・StoreKit・アプリアイコン・App Group には xcodeproj が必要。SwiftPM 単体では構成できない | TemioCore はローカル SwiftPM パッケージのまま CI でヘッドレス検証し、アプリ / Extension は xcodeproj（Xcode 手動管理）で構成 |

## 3. アーキテクチャ

レイヤード + SwiftUI の標準データフロー。外部フレームワークへの依存は Service Protocol の境界に閉じ込める。

```
┌─────────────────────────────────────────────────────────┐
│ Presentation (TemioApp / SwiftUI)                        │
│   Features/{Map, Discover, Calendar, Journal, ...}      │
│   DesignSystem (テーマ・タイポ・マーカー・コンポーネント)     │
└──────────────────────┬──────────────────────────────────┘
                       │ @Observable Model / DI (Environment)
┌──────────────────────▼──────────────────────────────────┐
│ Domain (TemioCore / SwiftPM)                             │
│   Models (SwiftData @Model, 1型1ファイル)                  │
│   Filtering (共通フィルタエンジン)                          │
│   Astronomy (自前天文計算)                                 │
└──────────────────────┬──────────────────────────────────┘
                       │ Service Protocols
┌──────────────────────▼──────────────────────────────────┐
│ Services (TemioCore)                                     │
│   WeatherService    → WeatherKit 実装 + TTL キャッシュ      │
│   AstronomyService  → 内部計算実装                          │
│   TideService       → 海しる API v3 実装                    │
│   LocationSearchService → MapKit 実装                     │
│   MapProvider       → AppleMapProvider / GoogleMapProvider │
│   SubscriptionService → StoreKit 2 実装                  │
└─────────────────────────────────────────────────────────┘
```

原則:

- **ドメインモデルは外部フレームワーク非依存**。MapKit / WeatherKit / 海しる / Google Maps の型を Model に保存しない。
- **MapProvider は protocol**。無料ユーザーは Apple 固定、Pro で切替 UI が有効化。無料版に Google Maps SDK を必須にしない（weak link + 動的チェック）。
- **フィルタリングは TemioCore の共通エンジン**。Map / Calendar / Discover / Journal が同じ述語を共有。
- **サービスはテスト可能な DI 境界**。本番実装とモック実装を protocol で差し替え、Spec §7 の通り本番連携をモックだけではテストしない（天文計算は決定的データで実測検証）。
- 不要な抽象化レイヤーは作らない。MVP に不要な層（UseCase 専用層など）は設けない。

## 4. ディレクトリ構成

```
temio/
├─ Package.swift                  # TemioCore (domain + services) の SwiftPM パッケージ
├─ temio.xcodeproj                # iOS アプリ + Share Extension (Phase 1 で追加)
├─ Temio/                         # アプリターゲット (SwiftUI, iOS)
│  ├─ TemioApp.swift
│  ├─ AppState.swift              # DI コンテナ・サインイン状態
│  ├─ Features/
│  │  ├─ Map/                     # 地図・マーカー・フィルタ UI
│  │  ├─ Discover/                # 検索・Inbox・スポット一覧
│  │  ├─ Calendar/                # 月/週/年/リスト・日付詳細
│  │  ├─ Journal/                 # 訪問記録の閲覧・作成
│  │  ├─ Locations/               # スポット詳細・編集・写真管理
│  │  └─ Settings/                # 設定・サブスク・潮汐キー管理
│  └─ DesignSystem/               # テーマ / タイポ / liquid-glass コンポーネント / マーカー
├─ TemioShareExtension/           # Phase 5 で追加
├─ Sources/TemioCore/
│  ├─ Models/                     # Location, Visit, Schedule, Tag, Source, Photo,
│  │                              # EnvironmentalCondition, WeatherForecast, TidePrediction ...
│  ├─ Services/                   # Protocol + 実装
│  │  ├─ Weather/  ├─ Astronomy/  ├─ Tide/  ├─ Search/
│  │  ├─ MapProvider/  └─ Subscription/
│  ├─ Astronomy/                  # 太陽・月の計算 (自前)
│  └─ Filtering/                  # 共通フィルタ述語
├─ Tests/TemioCoreTests/
├─ Tools/                         # GenerateIcon.swift など
├─ docs/ARCHITECTURE.md           # 本ドキュメント
└─ makefile / .github/workflows/ci.yml
```

責務が曖昧なディレクトリ名（Utils / Helpers / Logic）は使わない。

## 5. ドメインモデルとリレーション

SwiftData。1 型 1 ファイル。多数対多数は **片側のみ `@Relationship(inverse:)` を宣言**（本 SDK の制約。Location.tags 側で宣言、Tag.locations は素配列）。

```
Location (撮影スポット)
 ├─ name, latitude, longitude, address
 ├─ category: LocationCategory   # 固定 7 種 (自然・風景 / 天体・星景 / 花・植物 / 海・水辺 / 建築・街並み / 野生動物 / その他)
 ├─ memo, bestSeasonStart/End, timeOfDay（任意のおすすめ撮影時間帯）
 ├─ tags: [Tag]                  # M:N (Tag 側は inverse を持たない素配列)
 ├─ visits: [Visit]              # 1:N, cascade
 ├─ schedules: [Schedule]        # 1:N, cascade
 ├─ source: Source?              # 1:0..1 (共有元。SNS から直接登録された場合のみ)
 └─ photos: [Photo]              # 1:N (参考画像 / 自分の写真)

Visit (訪問記録)                  # 複数年分を同一 Location に紐付け
 ├─ location: Location
 ├─ visitedAt, memo, rating, shootingTime
 ├─ works: [Photo]               # 作例 (写真 / リンク)
 └─ environment: EnvironmentalCondition?   # 1:0..1, cascade

EnvironmentalCondition (自然環境スナップショット)
 ├─ weatherSummary, temperatureCelsius, cloudCover, windSpeed, precipitationChance
 ├─ moonPhaseName, moonIllumination
 ├─ tideEvents: [TideEvent]      # 満潮 / 干潮 + 潮位 (embeddable)
 └─ bloomingStatus, foliageStatus   # 開花状況 / 紅葉状況

Schedule (撮影予定)
 ├─ location: Location
 ├─ startsAt, endsAt
 ├─ status: ScheduleStatus       # wantToGo / planned / completed / canceled
 ├─ category, tags: [Tag], memo
 └─ reminderDate?

Tag ─ name (#Unique) ─ locations: [Location]   # inverse なし

Source (共有元 / Inbox)
 ├─ url, title, excerpt, previewImage, capturedAt
 └─ location: Location?          # nil = Inbox 未整理

Photo
 ├─ kind: PhotoKind              # reference / own / work
 ├─ assetIdentifier              # PHAsset localIdentifier (実データは写真ライブラリ参照)
 └─ caption, url?                # 参考画像は URL 保存

WeatherForecast (TTL キャッシュ)   ├─ locationKey, fetchedAt, hourly: [HourWeather]
TidePrediction (TTL キャッシュ)    ├─ stationCode, fetchedAt, events: [TideEvent]
```

設計上の要点:

- **Location は Visit / Schedule から独立**。Schedule を完了・削除しても Location や過去 Visit は残る（削除カスケードは Visit / Schedule → EnvironmentalCondition / Photo 方向にのみ張る）。
- **WeatherForecast / TidePrediction はキャッシュ用のモデル**。`fetchedAt` から TTL を判定し、WeatherKit 枠（R2）と海しるキー数（R1）を守る。過去の観測記録（Visit.environment）とは明確に区別して表示する。
- **Photo は PHAsset の localIdentifier を保持**し、画像データを重複保存しない。参考画像のみ URL / ダウンロードデータを保持。
- **CloudKit 移行（Phase 7）に向けた注意**：現行の非 optional リレーションと #Unique は CloudKit 同期で制約になる。Phase 7 で optional 化 + 重複検出に移行する（R7）。

## 6. MVP スコープ（無課金機能のみ）

**含める**

1. Phase 1: SwiftData モデル群（Spec §5 の全エンティティ）、デザインシステムの土台、スポット CRUD、カテゴリ・タグ
2. Phase 2: Apple MapKit による地図、マーカー、フィルタリング、地図からのスポット登録
3. Phase 3: カレンダー（月 / 週 / リスト、年表示は簡易）、撮影予定、訪問記録、ベストシーズン
4. Phase 4 のコア: 月齢・月相・出没・golden/blue hour の自前計算、WeatherKit 天気予報、カレンダーへの自然情報表示

**含めない（Phase 5 以降へ明示的に繰り越し）**

- Share Extension / Inbox の共有受付（Phase 5）
- Google Maps / Pro サブスクリプション（Phase 6）
- CloudKit 同期・App Store 公開準備（Phase 7）
- 潮汐データの実接続（Phase 4 後半。まずは UI 上の潮汐スロットを空表示で用意）

## 7. API 料金・ライセンス・運用制約

| 提供元 | 用途 | 料金 | ライセンス / 制約 |
| --- | --- | --- | --- |
| WeatherKit (Apple) | 天気予報 | 無料 50 万コール/月、超過は有料プラン | Developer Program メンバーシップに包含。繰越なし |
| 海しる API v3（海上保安庁 MSIL） | 潮汐予測 | 無料 | 要ユーザー登録 + サブスクリプションキー。**出典明記義務**。1 リクエスト 1000 レコード / 64MB。v2 は 2026-05 末終了 |
| MapKit (Apple) | 標準地図 | 無料 | Apple の利用規約に従う |
| Google Maps Platform | Pro 地図 | SKU 単位の月間無料枠 + 超過従量制（例: Map Tiles 10 万コール/月無料、Geocoding 1 万コール/月無料） | API キーは xcconfig 管理。Pro 収益とは別コストのため利用量モニタリング必須 |
| SwiftAA 等の外部天文ライブラリ | 月齢・月相 | 無料 OSS | **不採用**（Spec の「不要なサードパーティ依存を増やさない」方針）。golden/blue hour も自前計算 |

## 8. 実装ロードマップ

各フェーズの完了条件は「swift build / swift test / swift-format / swiftlint が緑 + シミュレータでの動作確認」。

### Phase 1: 基盤構築
- temio.xcodeproj を作成し、iOS アプリターゲットからローカルパッケージ TemioCore を参照
- TemioExport / TemioDesktop（macOS 実行可能ターゲット）は Spec 対象外のため削除
- Location.swift を 1 型 1 ファイルへ分割（7 ファイル）
- 全ドメインモデル実装（§5）とリレーション、ScheduleStatus の wantToGo 修正
- デザインシステムの土台（テーマ、タイポ、liquid-glass 前提のコンポーネント規約）
- スポット CRUD、カテゴリ・タグ管理、一覧
- 地図からのスポット追加では、地図の中心座標から住所を逆引きして入力する。住所は編集・省略可能。
- 検証: SwiftData リレーションテスト、複数年訪問、タグ M:N

### Phase 2: 地図
- MapKit 統合、カスタムマーカー、カテゴリ / タグ / 時間帯 / ステータス / 期間フィルタ（共通エンジン）
- 地図からのスポット新規登録、スポット詳細への遷移
- 外部ナビ起動（Apple Maps / Google Maps URL Scheme）

### Phase 3: カレンダー・スケジュール
- 月 / 週 / リスト表示（年表示は簡易版）、日付タップで詳細
- 撮影予定 CRUD（ステータス 4 種、リマインダーは UNUserNotificationCenter）
- 訪問記録 CRUD（PhotosPicker、評価、撮影時間、開花/紅葉状況）
- ベストシーズンの記録と年間計画ビュー

### Phase 4: 自然環境情報
- TemioCore/Astronomy: 月齢・月相・月照度・月出没・日出没・golden/blue hour（決定的テストデータで検証）
- WeatherKit 統合 + TTL キャッシュ
- 潮汐: 海しる API v3 統合（TideService）。出典明記 UI。キー管理
- カレンダー各日付への自然情報表示（予報値 / 計算値 / 観測記録の区別表示）

### Phase 5: 共有・メディア
- Share Extension（App Group 経由の Ingest）
- Inbox UI、未整理情報 → スポット昇格フロー、手動補完
- 参考画像の URL 取得（取得できる範囲のみ）、写真管理の強化

### Phase 6: Pro 機能
- StoreKit 2 サブスクリプション、購入復元、期限切れ / 取消処理
- Google Maps SDK 統合（Pro 限定）、MapProvider 切替
- 利用量モニタリングとコスト管理 UI

### Phase 7: 同期・品質改善
- CloudKit 同期（モデルの optional 化マイグレーション含む）
- エラーハンドリングの網羅、パフォーマンス最適化
- アクセシビリティ（Dynamic Type / VoiceOver / Reduce Motion）
- UI テスト、App Store 公開準備

## 9. 決定事項と未確定事項

**今回の設計で採用した前提**（ユーザー確認待ち、異議があれば修正する）:

- TemioExport ターゲット: Spec に含まれないため **削除**（後日エクスポート機能が必要になったら再設計）
- macOS / TemioDesktop: Spec は iPhone 専用のため **削除**
- 潮汐: **海しる API v3 を第一候補**、実装は Phase 4 後半
- 本設計文書: `docs/ARCHITECTURE.md` として保存 + チャットで提示

**未確定（Phase 開始前に再確認）**:

- 海しるのサブスクリプションキーを「ユーザー各自取得」にするか「アプリ配布キー」にするか（Phase 4 までに決定。配布キーは漏洩リスクとレート制限を考慮）
- StoreKit の価格帯・製品構成（Phase 6 までに決定）
- CloudKit 同期のマイグレーション方針詳細（Phase 7 までに決定）
