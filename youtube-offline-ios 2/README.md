# OfflineSaver（雛形 v0.1）

Safari拡張＋本体アプリで、許可のある動画（自分の動画、クリエイティブ・コモンズ等）を
iPhone内にオフライン保存するための雛形。画質上限は1080p（H.264＋AAC）。

## 構成

- `Extension/` — Safari Web Extension。YouTubeページのURL／タイトルを取得し、
  カスタムURLスキーム `offlinesaver://add?...` で本体アプリへ渡す
  （無料Apple IDではApp Groupsが使えないため、共有コンテナは使わない）
- `App/` — SwiftUI本体アプリ。キュー管理、ダウンロード、AVFoundationによる
  映像・音声のパススルー結合（ffmpeg不要）、Files保存
- `App/Extractor.swift` — URL解決の差し込み口。**v0.1ではスタブ**で、
  ここに埋め込みCPython＋yt-dlp＋JavaScriptCoreブリッジを実装するのが次の作業

## ビルド（GitHub Actions）

iMac（Monterey / Intel）ではXcode 27が動かないため、ビルドはCIで行う。

1. このフォルダをGitHubの公開リポジトリにpushする
   （SideStoreの自動更新には公開URLが要る。秘密情報は含めないこと）
2. Actionsタブ →「Build unsigned IPA」→ Run workflow でビルド確認する
3. リリースする時はタグを打つ: `git tag v0.1.0 && git push origin v0.1.0`
   → ReleaseにIPAと `source.json` が自動で出る
4. SideStoreの Sources に以下を追加すると、以降は更新通知＋ワンタップ更新になる
   `https://github.com/<owner>/<repo>/releases/latest/download/source.json`
5. インストール時は拡張を保持する選択（Keep App Extensions）をすること。
   無料Apple ID署名で7日ごとに更新（SideStoreの自動リフレッシュ）
6. iPhoneの 設定 → アプリ → Safari → 機能拡張 で OfflineSaver を有効化する

## 既知の制限（v0.1）

- Extractorがスタブのため、実際の取得はまだできない（キュー追加とUI確認用）
- 無料署名では7日で失効する。有料Developer Programなら1年＋App Groups可
- 1440p／4K（VP9・AV1＋Opus）は対象外。1080p以下のH.264＋AACのみ
- Bundle IDは `com.example.offlinesaver`。自分のものに変える場合は
  `project.yml` の2か所を変更する（拡張は本体の子IDにすること）

## 次の作業

1. BeeWare Python-Apple-support の `Python.xcframework` を組み込む
2. yt-dlpをアプリ内サンドボックスへ配置し、アプリ内更新できるようにする
3. EJSチャレンジソルバーをJavaScriptCore（またはQuickJS）ブリッジで実行する
4. `Extractor.swift` のスタブを上記ブリッジ呼び出しに差し替える
