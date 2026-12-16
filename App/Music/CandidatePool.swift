import Foundation
import MusicKit
import TempoRunKit

/// Finds songs for one music source, a round at a time.
actor CandidatePool {
    /// Rounds per search. The first ones hold the songs most likely to suit a run.
    static let rounds = 5

    private let source: MusicSource
    /// Library pages left to read, in random order. Set on first use.
    private var libraryPages: [Int]?

    init(_ source: MusicSource) {
        self.source = source
    }

    func songs(inRound round: Int) async throws -> [Song] {
        try await withRetry { try await self.requestSongs(inRound: round) }
    }

    private func requestSongs(inRound round: Int) async throws -> [Song] {
        switch (source, round) {
        case (.library, _): try await librarySongs()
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
        return try await withThrowingTaskGroup(of: Result<[Song], any Error>.self) { group in
            for playlist in playlists {
                group.addTask {
                    do {
                        let tracks = try await playlist.with([.tracks]).tracks ?? []
                        return .success(tracks.compactMap { if case .song(let song) = $0 { song } else { nil } })
                    } catch {
                        return .failure(error)
                    }
                }
            }
            // One playlist failing must not lose the others.
            let results = try await group.reduce(into: []) { $0.append($1) }
            let songs = results.flatMap { (try? $0.get()) ?? [] }
            if songs.isEmpty, case .failure(let error)? = results.first { throw error }
            return songs
        }
    }

    private func chartSongs() async throws -> [Song] {
        guard let genreID = source.genreID else { return [] }
        // Without a genre the request would return the charts for all music.
        guard let genre = try await MusicCatalogResourceRequest<Genre>(matching: \.id, equalTo: genreID).response().items.first
        else { return [] }
        var request = MusicCatalogChartsRequest(genre: genre, kinds: [.mostPlayed], types: [Song.self])
        request.limit = 100
        return try await request.response().songCharts.flatMap(\.items)
    }

    // MARK: Library

    /// The next page of the library. Pages come in random order, so each search starts from
    /// different songs, and never repeat within a search.
    ///
    /// Library songs have no preview of their own. The request asks for their catalog
    /// version, which does.
    private func librarySongs() async throws -> [Song] {
        if libraryPages == nil {
            let total = try await libraryPage(offset: 0, limit: 1).meta?.total ?? 0
            let pageCount = (total + LibraryPage.size - 1) / LibraryPage.size
            libraryPages = (0..<pageCount).shuffled()
        }
        guard let page = libraryPages?.last else { return [] }
        let songs = try await libraryPage(offset: page * LibraryPage.size, limit: LibraryPage.size).catalogSongs
        // Only now, so that a failed page is asked for again.
        libraryPages?.removeLast()
        return songs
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
    struct Catalog: Decodable { let data: [CatalogSong]? }

    /// Songs that Apple Music describes only partly are skipped instead of failing the page.
    struct CatalogSong: Decodable {
        let song: Song?
        init(from decoder: any Decoder) throws { song = try? Song(from: decoder) }
    }

    let data: [Item]
    let meta: Meta?

    var catalogSongs: [Song] { data.flatMap { $0.relationships?.catalog?.data ?? [] }.compactMap(\.song) }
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
