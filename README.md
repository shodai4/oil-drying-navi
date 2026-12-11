# 油絵・乾燥予測ナビ

油絵の具が乾くまでの目安を、6つの質問から見積もるiOSアプリ。レトロRPG風の画面で、マスコット「うるまる」が乾燥ペースに合わせて表情を変える。

- 指触乾燥（表面に触れて絵の具が指につかない）
- 重ね塗りができるころ
- ワニスで保護できるころ

結果画面から、指触乾燥の日を iOS カレンダー・リマインダー・Google カレンダーに登録できる。端末のローカル通知によるリマインドも予約できる。登録した作品は「作品一覧」に残り、残り日数と進捗バーで乾き具合が分かる。

## 画面

下タブ（`作品一覧` / `新規登録` / `絵具図鑑`）は全画面で常設。

タブバーは `ContentView` の `VStack(spacing: 0)` の最下段に置き、`frame(height: 52)` で高さを固定する。仕切り線も `frame(width: 1, height: 28)` と高さを明示する。`safeAreaInset(edge: .bottom)` に入れると高さが無限に測られてタブバーが画面全体を占有し、中身が高さ0に潰れる（build 13 の不具合。自己テストで再発を検出する）。

地色は `Retro.canvas`（レトロクリーム）。アプリ全体に `.preferredColorScheme(.light)` をかけ、シート（診断結果・絵具カタログ）は `.retroCanvasBackground()` で `presentationBackground` まで明るい地色にそろえる。端末がダークモードでも背景が暗くならない（build 15 の不具合。CI がシミュレータをダークモードにして起動し、地色の明るさで自動判定する）。

| 画面 | 内容 |
| --- | --- |
| 作品一覧（起動時） | ドット絵のタイトルロゴ、アトリエのステージにうるまる、RPG風のメッセージ枠、「新しく作品を登録する」、乾燥中の作品一覧（作品名・色・残り日数・進捗バー。タップで診断結果） |
| 作品名 | 作品名の入力（空欄なら自動命名）、よく使うサイズ（`S0号` `F3号` `F4号` `F6号`）のワンタップ追記、「この名前で次へ進む」「名前を自動にして進む」 |
| 質問（STEP 1/6〜6/6） | STEPゲージ（四角ドット）＋ステージのうるまる＋二重枠の選択肢。STEP 3 では「絵具名から選ぶ（ホルベイン）」から絵具カタログを開ける |
| 絵具カタログ（ホルベイン） | 検索、`すべて` / `速乾` / `ふつう` / `遅乾` の絞り込み、全107色の色見本＋乾燥区分＋複数選択。下部にうるまる付きのメッセージ枠（「○色 選択中！」）。新規登録から開いたときは右上の「決定(N)」で質問に戻る |
| 診断結果 | 指触乾燥の目安と予定日、乾燥進捗バー、うるまる、アドバイス、次の重ね塗り／完全乾燥（ニス）／選んだ絵具、リマインド通知の予約、Googleカレンダー登録、iOSカレンダー登録、リマインダー追加 |

### うるまる（9種）

`Resources/Assets.xcassets/urumaru_<name>.imageset` に96×96pxの透過PNG。SwiftUIでは `.interpolation(.none)` と `frame(width: 96/192, height: 96/192)` の整数倍指定で、ドットを潰さずに描く。

| アセット | 表情 | 使うところ |
| --- | --- | --- |
| `urumaru_base` | 基本 | 順調な乾燥、何も登録していない作品一覧 |
| `urumaru_happy` | 喜 | 乾ききった結果、作品名を入力しはじめたとき |
| `urumaru_angry` | 怒 | 14日以上かかる見込み |
| `urumaru_sad` | 哀 | 10〜13日かかる見込み |
| `urumaru_fun` | 楽 | 2日以内で乾く見込み、STEP 6/6 |
| `urumaru_sleep` | 寝 | 乾きはじめ（進捗34%未満） |
| `urumaru_surprised` | 驚 | 亀裂・剥離のリスクがある組み合わせ |
| `urumaru_think` | 考 | 6〜9日かかる見込み、質問中、絵具をまだ選んでいないカタログ |
| `urumaru_cheer` | 応援 | 通知を予約済み、絵具を選んだカタログ |

表情の選び方は `UrumaruFace.face(progress:touchDays:hasReminder:hasCrackRisk:)` に集約し、自己テストで9種すべてに届くことを確認している。

トップページ（作品一覧）のうるまるはタップできる（`StageView(onTapMascot:)`）。さわるたびに `UrumaruChatter.lines` のセリフが順番に切り替わり（一周するまで同じセリフにならない）、セリフに合った表情に変わり、軽く跳ねる。セリフは油絵の乾燥・画材の豆知識と応援の10種で、DotGothic16 に収録された文字だけを使う（自己テストが `cmap` で確認する）。

### フォント

ドット絵フォントの **DotGothic16**（PostScript名 `DotGothic16-Regular`、SIL Open Font License 1.1、Fontworks）を同梱し、全画面のテキストに使う。

- `Resources/Fonts/DotGothic16-Regular.ttf`
- `Resources/Fonts/OFL.txt`（ライセンス全文）
- `Resources/Info.plist` の `UIAppFonts` に登録
- 起動時（`OilDryingNaviApp.init()`）に `BundledFont.registerBundledFonts()` で `CTFontManagerRegisterFontsForURL` 登録。バンドル直下と `Fonts/` の両方を探し、`CTFontDescriptor` から実際の PostScript 名を取り出して `Retro.fontName` に使う（`UIAppFonts` だけで黙ってシステムフォントに戻らないようにする）
- `project.yml` の `sources` に `Resources/Fonts`（`buildPhase: resources`）を追加
- フォントに含まれない `▶` `◀` は `PixelArrow`（SwiftUI の `Shape`）で描く
- DotGothic16 は同じポイント数でもシステムフォントより小さく細く見えるため、画面の文字サイズはつぎの目安でそろえる。補足・ラベルは13pt以上、チップ・一覧・アドバイスなどよく読む文字は14〜16pt、ボタンと見出しは17pt。狭い場所は `lineLimit` と `minimumScaleFactor` で省略記号を出さない
- 自己テストが TTF の `name` テーブル（PostScript名 `DotGothic16-Regular`）と `cmap`（画面に出る日本語の収録）を確認し、CI はさらに CoreText で名前解決と組版、バンドル内の `UIAppFonts` の実ファイルを検証する

## 構成

| パス | 内容 |
| --- | --- |
| `project.yml` | XcodeGen 定義（Bundle ID: `com.shodai4.oildryingnavi`、iOS 17.0+） |
| `Sources/OilDryingNaviApp.swift` | アプリのエントリポイント |
| `Sources/ContentView.swift` | ルート（下タブ・画面の出し分け） |
| `Sources/HomeView.swift` | 作品一覧（ホーム） |
| `Sources/NewWorkView.swift` | 作品名と質問（STEP 1/6〜6/6） |
| `Sources/NewWorkFlow.swift` | 新規登録の流れ（作品名 → 質問 → 結果） |
| `Sources/CatalogView.swift` | 絵具カタログ（絵具図鑑タブ／質問からの選択） |
| `Sources/ResultScreen.swift` | 診断結果・カレンダー／リマインダー／通知 |
| `Sources/RetroTheme.swift` | レトロRPG風の色・二重枠・ボタン・ステージ |
| `Sources/BundledFont.swift` | 同楔フォントの登録と PostScript 名の解決（CoreText） |
| `Sources/UrumaruView.swift` | うるまるの描画（`.interpolation(.none)`・整数倍） |
| `Sources/Urumaru.swift` | 9種の表情と選び方（Foundation のみ） |
| `Sources/WorkRecord.swift` | 作品の記録と乾燥の計算、JSON保存の形（Foundation のみ） |
| `Sources/WorkStore.swift` | 作品の保存（UserDefaults） |
| `Sources/PaintSwatch.swift` | 絵具の色見本（顔料から近似色を作る） |
| `Sources/CatalogFilter.swift` | 速乾／ふつう／遅乾の絞り込み |
| `Sources/DryingModel.swift` | 質問の係数と乾燥日数の計算 |
| `Sources/HolbeinCatalog.swift` | ホルベイン公式カタログ全107色のデータ（生成ファイル） |
| `Resources/Info.plist` | アプリの設定（フォント・暗号化の申告・カレンダー／リマインダーの利用目的） |
| `Resources/Assets.xcassets` | アプリアイコン、タイトルロゴ、うるまる9種 |
| `Resources/Fonts` | DotGothic16（TTF）と OFL |
| `scripts/ci-testflight.sh` | 自己テスト・アーカイブ・書き出し・TestFlight アップロードの本体 |
| `scripts/selftest/main.swift` | カタログ・計算・作品記録・画像・フォントの自己テスト |
| `scripts/selftest/TrueTypeFont.swift` | TTF の `name` / `cmap` テーブルを読むヘルパー（自己テスト用） |
| `scripts/fontcheck/main.swift` | CoreText でフォント名解決と日本語組版を確かめる CI 用チェック |
| `tools/extract_catalog.py` | 公式カタログPDFから全色データを抽出して `tools/catalog.json` を作る |
| `tools/generate_catalog_swift.py` | `tools/catalog.json` から `Sources/HolbeinCatalog.swift` を生成する |
| `tools/verify_catalog.py` | 抽出データとSwiftの全項目を突き合わせる検証 |
| `.github/workflows/ios-build.yml` | GitHub Actions（main への push で TestFlight へ自動配信） |

## 計算

指触乾燥日数 = `max(1, round(3.0 × 各係数の積))` 日。

| STEP | 質問 | 選択肢と係数 |
| --- | --- | --- |
| 1 | 下地 | 吸収性（膠・石膏）0.7 / 標準（麻・綿）1.0 / 非吸収（油性）1.3 |
| 2 | 画用液 | アルキド樹脂 0.4 / リンシード 1.0 / ポピー・スタンド 1.6 / 揮発性のみ 0.3 |
| 3 | 使う絵具の色 | 速乾（アンバー・コバルト系）0.6 / ふつう（ウルトラマリンなど）1.0 / 遅乾（ホワイト・レーキ・黒系）2.0 |
| 4 | 塗りの厚み | 薄塗り 0.6 / 標準 1.0 / 厚塗り 2.5 |
| 5 | 部屋の状態 | 寒い・湿気 1.4 / 標準 1.0 / 暖かい・乾燥 0.7 |
| 6 | このあと、どうする | 重ね塗りを続ける / ニスで仕上げる / 乾かして保管する（係数はすべて 1.0。乾いたあとのアドバイスだけを変える） |

重ね塗りは指触乾燥の2倍、ワニス保護は指触乾燥×60日を30〜180日の範囲に収めた目安。吸収性の下地に揮発性の画用液だけを使った場合は、亀裂・剥離への注意を表示する。

STEP 3 では、色名・品番・顔料記号から公式カタログの色を選べる。選ぶとその色の実測日数を基準に計算し、何色か選んだときは、いちばん乾きの遅い色に合わせる（メーカー係数は重ねない）。

## 公式カタログ（ホルベイン 全107色）

ホルベイン画材の油絵具カタログ（HA-2611、2026年11月2日現在）の全色を収録している。数値は 0.15mm 厚・25℃・湿度55% の室内で測った指触乾燥時間にもとづく。

| 項目 | 内容 |
| --- | --- |
| 乾燥所要日数 | Ⅰ（2日前後かそれ以下）／Ⅱ（3日前後）／Ⅲ（4日前後）／Ⅳ（5日前後） |
| 絞り込み | 速乾＝Ⅰ、ふつう＝Ⅱ・Ⅲ、遅乾＝Ⅳ |
| 透明性 | 透明／半透明／半不透明／不透明（ゴールド・シルバーはカタログに記載なし） |
| 耐光性 | ＊〜＊＊＊＊ |
| 混色記号 | N は硫化物を含むため、シルバーホワイトとの混色を避ける |
| 毒性注意 | (Co) は溶解性コバルトを含む |
| 使用顔料 | PR177 などの C.I. 名 |
| 品番・シリーズ | 10ml／20ml／40ml／110ml の品番と、価格のシリーズ記号 A〜L |
| 価格 | 2026年11月2日現在の税込価格（20ml は A 550円〜I 5,060円） |

色見本は、カタログにRGBの記載がないため、使用顔料（C.I. 名）ごとの代表色から作った近似色（`Sources/PaintSwatch.swift`）。白を含む色は白を多めに混ぜ、金属色とアンティークカラーは個別の色を持つ。写真と厳密には一致しない。

## テスト

```sh
python3 tools/verify_catalog.py

swiftc -O -o /tmp/catalog-selftest \
  Sources/HolbeinCatalog.swift Sources/DryingModel.swift Sources/WorkRecord.swift \
  Sources/PaintSwatch.swift Sources/CatalogFilter.swift Sources/Urumaru.swift \
  Sources/NotificationPlan.swift Sources/UrumaruChatter.swift \
  scripts/selftest/main.swift
/tmp/catalog-selftest
```

`verify_catalog.py` は `tools/catalog.json` と `Sources/HolbeinCatalog.swift` の全項目（色名・乾燥区分・透明性・耐光性・混色記号・使用顔料・品番・価格）を突き合わせ、画面文言に絵文字がないことも確認する。

自己テストは次を確認する（CI がアーカイブ前に必ず実行する）。

- 公式カタログ107色の全項目と検索、乾燥計算（既存の回帰テスト）
- うるまる9種のアセット（Contents.json・96×96 PNG）とタイトルロゴ（760×244）
- ドット絵フォント（Info.plist の `UIAppFonts`・TTF・`project.yml` のパス）
- 作品記録の計算（指触乾燥日・予定日・進捗・残り日数）と JSON 往復
- 表情の使い分けが9種すべてに届くこと
- 絞り込みの内訳（速乾43・ふつう42・遅乾22）と色見本の形式
- 通知の予約日時（`NotificationPlan`）: 予定日の10:00・過去や直前は60秒後の代替・境界（2分前）・タイムゾーン付きの日時要素・0秒以下の通知を作らないこと
- `Info.plist` のカレンダー／リマインダーの利用目的4キーと、診断結果画面のメインアクター固定（build 14 のクラッシュ再発防止）
- うるまるのセリフ10種（重複なし・長さ・文末・表情のばらつき・一周で全種・フォントの収録文字）

## 登録

| 登録先 | タイトル | メモ |
| --- | --- | --- |
| iOSカレンダー | `油絵 指触乾燥目安`（作品名がある場合は `作品名：指触乾燥目安`） | 重ね塗り・ワニス目安と選んだ条件 |
| リマインダー | 同上（期日当日の10:00） | 同上 |
| Googleカレンダー | 同上（テンプレートをブラウザで開く） | 同上 |
| 通知 | `指触乾燥のころです`（作品名がある場合は `作品名：指触乾燥のころです`） | — |

## ビルド

```sh
xcodegen generate
xcodebuild build -project OilDryingNavi.xcodeproj -scheme OilDryingNavi \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## TestFlight 配信

`main` へ push すると GitHub Actions が `scripts/ci-testflight.sh` を実行し、自己テスト → フォント解決チェック → アーカイブ → バンドル内フォント検証 → 書き出し → TestFlight へのアップロードまで進む。ビルド番号には `github.run_number` を使う。IPA に `DotGothic16-Regular.ttf` と `Assets.car` が入っていることも確認する。

アップロードの**前**に `scripts/simulate-release-check.sh` が走る。App Store と同じ Release 構成をシミュレータ向けにビルドし、新品インストール（保存データなし）の初回起動で落ちないかを確認して、落ちたら TestFlight へ上げずにジョブを失敗させる。あわせてウィジェット拡張と PrivacyInfo.xcprivacy がバンドルに入っているか、画面が出ているか（上部が単色でないか・下タブバーが下端に収まっているか）、ダークモードでも地色が暗くならないかも判定する。バンドル内 `Info.plist` のカレンダー／リマインダーの利用目的も検証する。

### AdMob のバージョンと起動タイミング（2026-12-06 の審査却下対応）

- App Store 審査（1.0 build 36 / `645e2c5`）で Guideline 2.1.0「The app crashed after the initial launch.」で却下。シミュレータ（Debug も Release も）では再現せず、実機の App Store ビルドだけで起動直後に落ちる症状から、AdMob SDK 11.13.0（Xcode 15.3 でビルドされた静的ライブラリ）をアプリ起動時に初期化していたことを原因と判断した。Google Mobile Ads SDK が iOS 26 に対応したのは 12.10.0 からで、それ以前の SDK を iOS 26 実機の Release ビルドで起動すると SDK 初期化時に Swift のシンボル解決で落ちる報告が複数ある（「Failed to look up symbolic reference」「TestFlight だけで即クラッシュ」）。
- 対策として **GoogleMobileAds 13.13.0（Xcode 26.2 ビルド・iOS 26/27 対応）** へ更新し、Swift 名（`MobileAds` / `BannerView` / `InterstitialAd` / `Request` / `FullScreenContentDelegate`）へ移行した。
- SDK の初期化は `App.init` から外し、最初の画面が出てから `AdBootstrap.startOnce()` で1度だけ行う。`GADApplicationIdentifier` が広告枠IDでないときは初期化も読み込みもしない。

必要なリポジトリ Secrets:

| 名前 | 内容 |
| --- | --- |
| `APP_STORE_CONNECT_KEY_ID` | App Store Connect API キーの Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID |
| `APP_STORE_CONNECT_PRIVATE_KEY` | AuthKey_*.p8 の中身 |
| `APPLE_TEAM_ID` | チーム ID |

App Store Connect: Apple ID `6837710186`／Bundle ID `com.shodai4.oildryingnavi`／TestFlight 内部グループ「開発テスト」。
