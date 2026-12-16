import Foundation
import Synchronization
import Testing
@testable import TempoRunKit

@Suite("Playlist builder")
struct PlaylistBuilderTests {
    private let plan = RunPlan(cadence: Cadence(165), sources: [.pop], minutes: 15)

    private func build(_ analyzer: StubAnalyzer, limits: PlaylistBuilder.Limits = .init(), _ batches: [Track]...) async throws -> BuiltPlaylist {
        let candidates = AsyncThrowingStream<[Track], any Error> { continuation in
            for batch in batches { continuation.yield(batch) }
            continuation.finish()
        }
        return try await PlaylistBuilder(analyzer: analyzer, limits: limits).build(plan: plan, candidates: candidates) { _ in }
    }

    @Test("Keeps only songs that fit the cadence")
    func keepsFittingSongs() async throws {
        let analyzer = StubAnalyzer(["a": 165, "b": 120, "c": 83])
        let playlist = try await build(analyzer, [.stub("a"), .stub("b"), .stub("c")])
        #expect(playlist.songs.map(\.track.id) == ["a", "c"])
        #expect(playlist.songs.map(\.stepsPerMinute) == [165, 166])
    }

    @Test("Stops once the songs cover the run")
    func stopsWhenCovered() async throws {
        let analyzer = StubAnalyzer(fallback: 165)
        let playlist = try await build(analyzer, limits: .init(concurrency: 1), (0..<40).map { .stub("\($0)") })
        #expect(playlist.songs.count == 4)
        #expect(playlist.duration == 16 * 60)
        #expect(playlist.coversRun)
        #expect(analyzer.measuredIDs.count < 10)
    }

    @Test("Uses at most two songs per artist")
    func capsArtists() async throws {
        let analyzer = StubAnalyzer(fallback: 165)
        let playlist = try await build(analyzer, (0..<6).map { .stub("\($0)", artist: $0 < 5 ? "Queen" : "ABBA") })
        #expect(playlist.songs.filter { $0.track.artist == "Queen" }.count == 2)
        #expect(playlist.songs.contains { $0.track.artist == "ABBA" })
    }

    @Test("Treats versions of a song as the same song")
    func dropsVersions() async throws {
        let analyzer = StubAnalyzer(fallback: 169)
        let playlist = try await build(
            analyzer,
            [.stub("1", title: "Take On Me", artist: "a-ha"),
             .stub("2", title: "Take On Me (2015 Remastered)", artist: "A-ha"),
             .stub("3", title: "Take on Me - Single Version", artist: "a-ha")]
        )
        #expect(playlist.songs.map(\.track.id) == ["1"])
    }

    @Test("Skips songs without a preview")
    func skipsMissingPreviews() async throws {
        let analyzer = StubAnalyzer(fallback: 165)
        let playlist = try await build(analyzer, [.stub("a", hasPreview: false), .stub("b")])
        #expect(playlist.songs.map(\.track.id) == ["b"])
        #expect(analyzer.measuredIDs == ["b"])
    }

    @Test("Carries on when one song cannot be measured")
    func toleratesFailures() async throws {
        let analyzer = StubAnalyzer(fallback: 165, failing: ["a"])
        let playlist = try await build(analyzer, [.stub("a"), .stub("b")])
        #expect(playlist.songs.map(\.track.id) == ["b"])
    }

    @Test("Reports an error when nothing can be measured")
    func failsWhenOffline() async {
        let analyzer = StubAnalyzer(failsAlways: true)
        await #expect(throws: PlaylistBuilderError.analysisUnavailable) {
            try await build(analyzer, (0..<100).map { .stub("\($0)") })
        }
        #expect(analyzer.measuredIDs.count < 30)
    }

    @Test("Keeps what it found when the connection drops")
    func keepsSongsWhenConnectionDrops() async throws {
        let failing = Set((3..<60).map(String.init))
        let analyzer = StubAnalyzer(fallback: 165, failing: failing)
        let playlist = try await build(analyzer, (0..<60).map { .stub("\($0)") })
        #expect(playlist.songs.map(\.track.id) == ["0", "1", "2"])
        #expect(playlist.wasInterrupted)
        #expect(analyzer.measuredIDs.count < 20)
    }

    @Test("Returns a short playlist when too few songs fit")
    func shortPlaylist() async throws {
        let playlist = try await build(StubAnalyzer(["a": 165], fallback: 100), [.stub("a"), .stub("b")])
        #expect(playlist.songs.count == 1)
        #expect(!playlist.coversRun)
        #expect(!playlist.wasInterrupted)
    }

    @Test("Says how many minutes are missing", arguments: [(35.0, 0), (34.9, 0), (34.2, 1), (30.0, 5), (40.0, 0)])
    func missingMinutes(found: Double, expected: Int) {
        let playlist = BuiltPlaylist(songs: [MatchedSong(track: .stub("a", minutes: found), stepsPerMinute: 165)], targetDuration: 35 * 60)
        #expect(playlist.missingMinutes == expected)
        #expect(playlist.coversRun == (expected == 0))
    }

    @Test("Never checks more songs than the limit")
    func respectsLimit() async throws {
        let analyzer = StubAnalyzer(fallback: 100)
        _ = try await build(analyzer, limits: .init(checkedSongs: 12), (0..<50).map { .stub("\($0)") }, (50..<90).map { .stub("\($0)") })
        #expect(analyzer.measuredIDs.count == 12)
    }

    @Test("Progress only moves forward")
    func progress() async throws {
        let updates = Mutex<[BuildProgress]>([])
        let candidates = stream((0..<10).map { .stub("\($0)") })
        _ = try await PlaylistBuilder(analyzer: StubAnalyzer(fallback: 165)).build(plan: plan, candidates: candidates) { update in
            updates.withLock { $0.append(update) }
        }
        let seen = updates.withLock { $0 }
        #expect(!seen.isEmpty)
        #expect(zip(seen, seen.dropFirst()).allSatisfy { $0.checkedSongs < $1.checkedSongs && $0.foundDuration <= $1.foundDuration })
        #expect(seen.last?.fraction == 1)
    }

    @Test("Stops when cancelled")
    func cancellation() async {
        struct SlowAnalyzer: TempoAnalyzing {
            func beatsPerMinute(of track: Track) async throws -> Double? {
                try await Task.sleep(for: .seconds(30))
                return 165
            }
        }
        let plan = plan
        let task = Task {
            try await PlaylistBuilder(analyzer: SlowAnalyzer()).build(plan: plan, candidates: stream([.stub("a")])) { _ in }
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test("Pools are mixed evenly")
    func interleaving() {
        let mixed = interleaved([[.stub("a1"), .stub("a2"), .stub("a3")], [.stub("b1")], [.stub("c1"), .stub("c2")]])
        #expect(mixed.map(\.id) == ["a1", "b1", "c1", "a2", "c2", "a3"])
    }
}
