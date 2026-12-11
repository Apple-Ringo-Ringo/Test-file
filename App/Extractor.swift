import Foundation

/// 解決済みメディア。映像はH.264、音声はAACを前提とする（1080p上限）。
struct ResolvedMedia {
    var title: String
    var videoURL: URL
    /// 映像と音声が分離している場合のみ。nilならvideoURL単体で完結する。
    var audioURL: URL?
}

protocol Extractor {
    func resolve(sourceURL: String, maxHeight: Int) async throws -> ResolvedMedia
}

enum ExtractorError: LocalizedError {
    case notImplemented

    var errorDescription: String? {
        switch self {
        case .notImplemented:
            return "Extractor未実装（v0.1雛形）。埋め込みCPython＋yt-dlpブリッジの実装が次の作業。"
        }
    }
}

/// v0.1のスタブ。次工程で以下に差し替える:
/// 1. BeeWare Python.xcframework でCPythonをアプリ内実行
/// 2. yt-dlpをライブラリとして呼び、形式URLだけを解決させる
/// 3. EJSチャレンジはJavaScriptCore / QuickJSブリッジで実行
///    （iOSは子プロセス不可のため、yt-dlpの外部ランタイム呼び出しは使えない）
struct StubExtractor: Extractor {
    func resolve(sourceURL: String, maxHeight: Int) async throws -> ResolvedMedia {
        throw ExtractorError.notImplemented
    }
}
