import Foundation
import Synchronization
@testable import TempoRunKit

extension Track {
    /// A four minute song with a preview, so tests only spell out what matters to them.
    static func stub(_ id: String, title: String? = nil, artist: String? = nil, minutes: Double = 4, hasPreview: Bool = true) -> Track {
        Track(
            id: id,
            title: title ?? "Song \(id)",
            artist: artist ?? "Artist \(id)",
            duration: minutes * 60,
            previewURL: hasPreview ? URL(string: "https://example.com/\(id).m4a") : nil
        )
    }
}

struct AnalysisFailure: Error {}

/// Returns tempos from a table and records which songs were measured.
final class StubAnalyzer: TempoAnalyzing {
    private let tempos: [String: Double]
    private let fallback: Double?
    private let failing: Set<String>
    private let failsAlways: Bool
    private let measured = Mutex<[String]>([])

    init(_ tempos: [String: Double] = [:], fallback: Double? = nil, failing: Set<String> = [], failsAlways: Bool = false) {
        self.tempos = tempos
        self.fallback = fallback
        self.failing = failing
        self.failsAlways = failsAlways
    }

    var measuredIDs: [String] { measured.withLock { $0 } }

    func beatsPerMinute(of track: Track) async throws -> Double? {
        measured.withLock { $0.append(track.id) }
        if failsAlways || failing.contains(track.id) { throw AnalysisFailure() }
        return tempos[track.id] ?? fallback
    }
}

func stream(_ batches: [Track]...) -> AsyncThrowingStream<[Track], any Error> {
    AsyncThrowingStream { continuation in
        for batch in batches { continuation.yield(batch) }
        continuation.finish()
    }
}
