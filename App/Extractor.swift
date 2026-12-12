import Foundation

/// 解決済みメディア。映像はH.264、音声はAACを前提とする（1080p上限）。
struct ResolvedMedia {
    var title: String
    var videoURL: URL
    /// 映像と音声が分離している場合のみ。nilならvideoURL単体で完結する。
    var audioURL: URL?
    var headers: [String: String] = [:]
}

protocol Extractor {
    func resolve(sourceURL: String, maxHeight: Int) async throws -> ResolvedMedia
}

enum ExtractorError: LocalizedError {
    case pythonUnavailable(String)
    case pythonFailed(String)

    var errorDescription: String? {
        switch self {
        case .pythonUnavailable(let detail):
            return "Python初期化失敗: \(detail)"
        case .pythonFailed(let detail):
            return detail
        }
    }
}
