import Foundation

/// A song from the Apple Music catalog, reduced to what TempoRun needs.
public struct Track: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let artist: String
    public let duration: TimeInterval
    public let previewURL: URL?
    public let artworkURL: URL?

    public init(id: String, title: String, artist: String, duration: TimeInterval, previewURL: URL?, artworkURL: URL? = nil) {
        self.id = id
        self.title = title
        self.artist = artist
        self.duration = duration
        self.previewURL = previewURL
        self.artworkURL = artworkURL
    }

    /// Identifies a song across its versions, so "Take On Me" and
    /// "Take On Me (2015 Remastered)" count as the same song.
    var songKey: String {
        let withoutVersion = title
            .replacing(/\s*[(\[][^)\]]*[)\]]/, with: "")
            .replacing(/\s+-\s+.*$/, with: "")
        let name = Self.normalized(withoutVersion)
        return (name.isEmpty ? Self.normalized(title) : name) + "|" + artistKey
    }

    var artistKey: String { Self.normalized(artist) }

    private static func normalized(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        let letters = folded.filter { $0.isLetter || $0.isNumber }
        return letters.isEmpty ? folded : letters
    }
}

/// Takes one track from each pool in turn, so every music source gets a fair share.
public func interleaved(_ pools: [[Track]]) -> [Track] {
    let longest = pools.map(\.count).max() ?? 0
    return (0..<longest).flatMap { index in
        pools.compactMap { $0.indices.contains(index) ? $0[index] : nil }
    }
}
