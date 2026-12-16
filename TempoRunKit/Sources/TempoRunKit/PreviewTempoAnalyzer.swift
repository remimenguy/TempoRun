import AVFoundation
import Foundation
import MusicUnderstanding

public enum TempoAnalysisError: Error {
    case noResult
}

/// Measures tempo on the device from a song's 30 second preview.
public struct PreviewTempoAnalyzer: TempoAnalyzing {
    /// Fetches a preview and returns a temporary file that the analyzer deletes.
    public typealias Download = @Sendable (URL) async throws -> URL

    /// Half of a preview. In a test with 38 songs it gave the same tempo as the whole preview,
    /// in about half the time.
    private static let measuredSeconds = 15.0

    private let cache: TempoCache
    private let download: Download

    public init(cache: TempoCache, download: @escaping Download = Self.downloadPreview) {
        self.cache = cache
        self.download = download
    }

    public func beatsPerMinute(of track: Track) async throws -> Double? {
        switch await cache.entry(for: track.id) {
        case .tempo(let tempo): return tempo
        case .noBeat: return nil
        case nil: break
        }
        guard let previewURL = track.previewURL else { return nil }

        let file = try await download(previewURL)
        defer { try? FileManager.default.removeItem(at: file) }

        let rhythm: RhythmResult?
        do {
            let excerpt = try AudioExcerpt.middle(of: file, seconds: Self.measuredSeconds)
            defer { excerpt.map { try? FileManager.default.removeItem(at: $0) } }
            let session = try await MusicUnderstandingSession(asset: AVURLAsset(url: excerpt ?? file))
            rhythm = try await session.analyze(for: [.rhythm]).rhythm
        } catch {
            try Task.checkCancellation()
            throw error
        }
        // A cancelled analysis can also return an empty result instead of throwing.
        // Remembering it would hide the song from every later search.
        try Task.checkCancellation()
        guard let rhythm else { throw TempoAnalysisError.noResult }

        let tempo = rhythm.beatsPerMinute.map(Double.init)
        await cache.store(tempo, for: track.id)
        return tempo
    }

    /// Nothing is cached on disk: the preview only exists while it is being measured.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }()

    public static let downloadPreview: Download = { url in
        let (download, response) = try await session.download(from: url)
        // The file keeps its extension because the audio reader relies on it.
        let file = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appendingPathExtension(url.pathExtension.isEmpty ? "m4a" : url.pathExtension)
        try FileManager.default.moveItem(at: download, to: file)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            try? FileManager.default.removeItem(at: file)
            throw URLError(.badServerResponse)
        }
        return file
    }
}
