import Foundation
import AVFoundation

enum MuxerError: LocalizedError {
    case missingTrack
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingTrack: return "映像または音声トラックが見つからない"
        case .exportFailed(let detail): return "結合に失敗: \(detail)"
        }
    }
}

/// H.264映像＋AAC音声を再エンコードなし（パススルー）でMP4に結合する。
enum Muxer {
    static func mux(video: URL, audio: URL, output: URL) async throws {
        let videoAsset = AVURLAsset(url: video)
        let audioAsset = AVURLAsset(url: audio)

        guard let videoTrack = try await videoAsset.loadTracks(withMediaType: .video).first,
              let audioTrack = try await audioAsset.loadTracks(withMediaType: .audio).first else {
            throw MuxerError.missingTrack
        }

        let composition = AVMutableComposition()
        guard let compositionVideo = composition.addMutableTrack(
                withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              let compositionAudio = composition.addMutableTrack(
                withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw MuxerError.missingTrack
        }

        let videoRange = try await videoTrack.load(.timeRange)
        let audioRange = try await audioTrack.load(.timeRange)
        try compositionVideo.insertTimeRange(videoRange, of: videoTrack, at: .zero)
        try compositionAudio.insertTimeRange(audioRange, of: audioTrack, at: .zero)
        compositionVideo.preferredTransform = try await videoTrack.load(.preferredTransform)

        if FileManager.default.fileExists(atPath: output.path) {
            try FileManager.default.removeItem(at: output)
        }

        guard let exporter = AVAssetExportSession(
            asset: composition, presetName: AVAssetExportPresetPassthrough) else {
            throw MuxerError.exportFailed("export sessionを作成できない")
        }
        exporter.outputURL = output
        exporter.outputFileType = .mp4
        exporter.shouldOptimizeForNetworkUse = true

        await exporter.export()
        guard exporter.status == .completed else {
            throw MuxerError.exportFailed(exporter.error?.localizedDescription ?? "unknown")
        }
    }
}
