import Foundation
import AVFoundation

enum StreamDownloader {
    /// 映像（と分離音声）をダウンロードし、必要なら結合してDocumentsへ保存する。
    static func downloadAndMux(media: ResolvedMedia) async throws -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let safeTitle = sanitize(media.title)
        let output = documents.appendingPathComponent("\(safeTitle).mp4")

        let videoFile = try await download(media.videoURL, suffix: "video.mp4", headers: media.headers)
        defer { try? FileManager.default.removeItem(at: videoFile) }

        guard let audioURL = media.audioURL else {
            try replaceItem(at: output, with: videoFile)
            return output
        }

        let audioFile = try await download(audioURL, suffix: "audio.m4a", headers: media.headers)
        defer { try? FileManager.default.removeItem(at: audioFile) }

        try await Muxer.mux(video: videoFile, audio: audioFile, output: output)
        return output
    }

    private static func download(_ url: URL, suffix: String, headers: [String: String]) async throws -> URL {
        var request = URLRequest(url: url)
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        let (temporary, response) = try await URLSession.shared.download(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString)-\(suffix)")
        try FileManager.default.moveItem(at: temporary, to: destination)
        return destination
    }

    private static func replaceItem(at output: URL, with source: URL) throws {
        if FileManager.default.fileExists(atPath: output.path) {
            try FileManager.default.removeItem(at: output)
        }
        try FileManager.default.copyItem(at: source, to: output)
    }

    private static func sanitize(_ title: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = title.components(separatedBy: invalid).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "video" : String(cleaned.prefix(120))
    }
}
