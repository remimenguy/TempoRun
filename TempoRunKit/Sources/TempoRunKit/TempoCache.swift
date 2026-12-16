import Foundation

/// Remembers measured tempos so a song is only measured once.
///
/// Only the number is kept, never the audio.
public actor TempoCache {
    public enum Entry: Equatable, Sendable {
        case tempo(Double)
        case noBeat
    }

    private let fileURL: URL?
    /// Beats per minute by song ID. Zero means the song has no clear beat.
    private var tempos: [String: Double]
    private var hasChanges = false

    /// - Parameter fileURL: Where to keep tempos between launches, or `nil` to keep them in memory.
    public init(fileURL: URL? = nil) {
        self.fileURL = fileURL
        let stored = fileURL.flatMap { try? Data(contentsOf: $0) }
        // The cache can always be rebuilt, so a damaged file is treated as empty.
        tempos = stored.flatMap { try? JSONDecoder().decode([String: Double].self, from: $0) } ?? [:]
    }

    public func entry(for id: String) -> Entry? {
        tempos[id].map { $0 > 0 ? .tempo($0) : .noBeat }
    }

    public func store(_ tempo: Double?, for id: String) {
        tempos[id] = tempo ?? 0
        hasChanges = true
    }

    public func save() {
        guard hasChanges, let fileURL else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(tempos).write(to: fileURL, options: .atomic)
            hasChanges = false
        } catch {
            // Losing the cache only makes the next search slower.
        }
    }
}
