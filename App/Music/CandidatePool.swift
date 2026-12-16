import Foundation
import MusicKit
import TempoRunKit

/// Finds songs for one music source, a round at a time.
struct CandidatePool: Sendable {
    /// Rounds per search. The first ones hold the songs most likely to suit a run.
    static let rounds = 5

    let source: MusicSource

    init(_ source: MusicSource) {
        self.source = source
    }

    func songs(inRound round: Int) async throws -> [Song] {
        switch (source, round) {
        case (.library, _): try await librarySongs(page: round)
        case (_, 1): try await chartSongs()
        case (_, 0): try await playlistSongs(matching: "\(source.searchTerm) running")
        case (_, 2): try await playlistSongs(matching: "\(source.searchTerm) workout")
        case (_, 3): try await playlistSongs(matching: "\(source.searchTerm) energy")
        default: try await playlistSongs(matching: "\(source.searchTerm) hits")
        }
    }

    // MARK: Catalog

    private func playlistSongs(matching term: String) async throws -> [Song] {
        var request = MusicCatalogSearchRequest(term: term, types: [Playlist.self])
        request.limit = 4
        let playlists = try await request.response().playlists
        return try await withThrowingTaskGroup(of: [Song].self) { group in
            for playlist in playlists {
                group.addTask {
                    let tracks = try await playlist.with([.tracks]).tracks ?? []
                    return tracks.compactMap { if case .song(let song) = $0 { song } else { nil } }
                }
            }
            return try await group.reduce(into: []) { $0 += $1 }
        }
    }

    private func chartSongs() async throws -> [Song] {
        guard let genreID = source.genreID else { return [] }
        let genre = try await MusicCatalogResourceRequest<Genre>(matching: \.id, equalTo: genreID).response().items.first
        var request = MusicCatalogChartsRequest(genre: genre, kinds: [.mostPlayed], types: [Song.self])
        request.limit = 100
        return try await request.response().songCharts.flatMap(\.items)
    }

    // MARK: Library

    /// A random page of the library, so each search starts from different songs.
    ///
    /// Library songs have no preview of their own. The request asks for their catalog
    /// version, which does.
    private func librarySongs(page: Int) async throws -> [Song] {
        let total = try await libraryPage(offset: 0, limit: 1).meta?.total ?? 0
        let pageCount = (total + LibraryPage.size - 1) / LibraryPage.size
        guard page < pageCount else { return [] }
        let offset = Int.random(in: 0..<pageCount) * LibraryPage.size
        return try await libraryPage(offset: offset, limit: LibraryPage.size).catalogSongs
    }

    private func libraryPage(offset: Int, limit: Int) async throws -> LibraryPage {
        var url = URL(string: "https://api.music.apple.com/v1/me/library/songs")!
        url.append(queryItems: [
            URLQueryItem(name: "include", value: "catalog"),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ])
        let response = try await MusicDataRequest(urlRequest: URLRequest(url: url)).response()
        return try JSONDecoder().decode(LibraryPage.self, from: response.data)
    }
}

/// A page of library songs, reduced to their catalog versions.
private struct LibraryPage: Decodable {
    static let size = 100

    struct Meta: Decodable { let total: Int }
    struct Item: Decodable { let relationships: Relationships? }
    struct Relationships: Decodable { let catalog: Catalog? }
    struct Catalog: Decodable { let data: [Song] }

    let data: [Item]
    let meta: Meta?

    var catalogSongs: [Song] { data.flatMap { $0.relationships?.catalog?.data ?? [] } }
}

private extension MusicSource {
    var searchTerm: String {
        switch self {
        case .hipHop: "hip hop"
        case .rnb: "r&b"
        default: title.lowercased()
        }
    }

    /// Apple Music's genre ID, used for charts.
    var genreID: MusicItemID? {
        switch self {
        case .pop: "14"
        case .rock: "21"
        case .hipHop: "18"
        case .electronic: "7"
        case .rnb: "15"
        case .latin: "12"
        case .afrobeats, .library: nil
        }
    }
}
