import Foundation
import Synchronization
import Testing
@testable import TempoRunKit

@MainActor
@Suite("Run model")
struct RunModelTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    private func makeModel(_ music: StubMusic = StubMusic(), analyzer: any TempoAnalyzing = StubAnalyzer(fallback: 165), creationTimeout: Duration = .seconds(30)) -> RunModel {
        RunModel(music: music, analyzer: analyzer, defaults: defaults, creationTimeout: creationTimeout)
    }

    private func search(_ model: RunModel) async {
        model.findSongs()
        await model.search?.value
    }

    @Test("Goes from planning to a created playlist")
    func happyPath() async {
        let music = StubMusic()
        let model = makeModel(music)
        await search(model)
        #expect(model.phase == .review)
        #expect(model.playlistName == "Steady run 165")
        #expect(model.playlist?.coversRun == true)

        model.playlistName = "  Sunday loop "
        await model.createPlaylist()
        #expect(model.phase == .created(CreatedPlaylist(name: "Sunday loop", songCount: 9, url: nil)))
        #expect(model.problem == nil)
    }

    @Test("An empty name falls back to the suggested one")
    func emptyName() async {
        let music = StubMusic()
        let model = makeModel(music)
        await search(model)
        model.playlistName = "   "
        await model.createPlaylist()
        #expect(music.createdNames == ["Steady run 165"])
    }

    @Test("Explains access problems", arguments: [
        (MusicAccessError.denied, RunProblem.accessDenied),
        (.subscriptionNeeded, .subscriptionNeeded),
        (.syncLibraryOff, .syncLibraryOff),
        (.restricted, .accessRestricted),
        (.accountNeedsAttention, .accountNeedsAttention),
        (.appNotAccepted, .appNotAccepted)
    ])
    func accessProblems(error: MusicAccessError, expected: RunProblem) async {
        let model = makeModel(StubMusic(accessError: error))
        await search(model)
        #expect(model.phase == .setup)
        #expect(model.problem == expected)
    }

    @Test("Explains that the phone is offline")
    func offline() async {
        let model = makeModel(analyzer: StubAnalyzer(failsAlways: true))
        await search(model)
        #expect(model.phase == .setup)
        #expect(model.problem == .offline)
    }

    @Test("Says when no song fits")
    func noSongs() async {
        let model = makeModel(analyzer: StubAnalyzer(fallback: 100))
        await search(model)
        #expect(model.phase == .setup)
        #expect(model.problem == .noSongs)
    }

    @Test("A cancelled search never comes back")
    func cancelSearch() async {
        let music = StubMusic(accessDelay: .milliseconds(50))
        let model = makeModel(music)
        model.findSongs()
        let cancelled = model.search
        model.cancelSearch()
        #expect(model.phase == .setup)
        await cancelled?.value
        #expect(model.phase == .setup)
        #expect(model.problem == nil)
        #expect(model.playlist == nil)
    }

    @Test("Tapping Create twice makes one playlist")
    func doubleCreate() async {
        let music = StubMusic(createDelay: .milliseconds(30))
        let model = makeModel(music)
        await search(model)
        async let first: Void = model.createPlaylist()
        async let second: Void = model.createPlaylist()
        _ = await (first, second)
        #expect(music.createdNames.count == 1)
    }

    @Test("Keeps the songs when the playlist cannot be created")
    func failedCreate() async {
        let model = makeModel(StubMusic(createFails: true))
        await search(model)
        await model.createPlaylist()
        #expect(model.phase == .review)
        #expect(model.problem == .playlistNotCreated)
        #expect(model.playlist?.songs.isEmpty == false)
    }

    @Test("Gives the songs back when Apple Music never answers")
    func stalledCreate() async {
        let model = makeModel(StubMusic(createStalls: true), creationTimeout: .milliseconds(50))
        await search(model)
        await model.createPlaylist()
        #expect(model.phase == .review)
        #expect(model.problem == .playlistNotCreated)
    }

    @Test("Removing every song goes back to planning")
    func removeAll() async {
        let model = makeModel()
        await search(model)
        for song in model.playlist?.songs ?? [] { model.remove(song) }
        #expect(model.phase == .setup)
        #expect(model.playlist == nil)
    }

    @Test("Playing a second song stops the first, and songs stop on their own")
    func playback() async {
        let model = makeModel(StubMusic(songLength: .milliseconds(20)))
        await search(model)
        let songs = model.playlist?.songs ?? []
        model.togglePlaying(songs[0])
        model.togglePlaying(songs[1])
        #expect(model.playingSongID == songs[1].id)
        await model.playback?.value
        #expect(model.playingSongID == nil)
        model.togglePlaying(songs[0])
        model.togglePlaying(songs[0])
        #expect(model.playingSongID == nil)
        #expect(model.problem == nil)
    }

    @Test("The plan is remembered")
    func planPersists() {
        let model = makeModel()
        model.plan.cadence = Cadence(178)
        model.plan.toggle(.latin)
        model.plan.minutes = 60
        #expect(makeModel().plan == model.plan)
    }

    @Test("A new playlist from the widget uses its cadence and length, and keeps the music")
    func newPlaylistWithPreset() async {
        // Songs measured at 172 BPM, so they fit the widget's cadence.
        let model = makeModel(analyzer: StubAnalyzer(fallback: 172))
        model.plan.toggle(.latin)
        model.startNewPlaylist(cadence: Cadence(172), minutes: 20)
        #expect(model.plan == RunPlan(cadence: Cadence(172), sources: [.pop, .rock, .latin], minutes: 20))
        guard case .searching(let progress) = model.phase else {
            Issue.record("Expected a search, got \(model.phase)")
            return
        }
        #expect(progress.targetDuration == 20 * 60)
        await model.search?.value
        #expect(model.phase == .review)
    }

    @Test("A new playlist from the quick action replaces the one under review")
    func newPlaylistFromReview() async {
        let model = makeModel()
        await search(model)
        #expect(model.phase == .review)
        model.startNewPlaylist()
        guard case .searching = model.phase else {
            Issue.record("Expected a new search, got \(model.phase)")
            return
        }
        #expect(model.plan == RunPlan())
    }

    @Test("A new playlist never cuts off one being saved")
    func newPlaylistWhileCreating() async {
        let model = makeModel(StubMusic(createDelay: .milliseconds(200)))
        await search(model)
        let saving = Task { await model.createPlaylist() }
        while model.phase != .creating { await Task.yield() }
        model.startNewPlaylist(cadence: Cadence(180))
        #expect(model.phase == .creating)
        #expect(model.plan.cadence == Cadence(165))
        await saving.value
    }

    @Test("Searching needs at least one music source")
    func needsSource() {
        let model = makeModel()
        for source in model.plan.sources { model.plan.toggle(source) }
        #expect(!model.canSearch)
        model.findSongs()
        #expect(model.phase == .setup)
        #expect(model.search == nil)
    }
}

final class StubMusic: MusicService {
    private let accessError: MusicAccessError?
    private let accessDelay: Duration
    private let createDelay: Duration
    private let createFails: Bool
    private let createStalls: Bool
    private let songLength: Duration
    private let names = Mutex<[String]>([])

    init(accessError: MusicAccessError? = nil, accessDelay: Duration = .zero, createDelay: Duration = .zero, createFails: Bool = false, createStalls: Bool = false, songLength: Duration = .zero) {
        self.accessError = accessError
        self.accessDelay = accessDelay
        self.createDelay = createDelay
        self.createFails = createFails
        self.createStalls = createStalls
        self.songLength = songLength
    }

    var createdNames: [String] { names.withLock { $0 } }

    func requestAccess() async throws {
        try await Task.sleep(for: accessDelay)
        if let accessError { throw accessError }
    }

    func candidates(for plan: RunPlan) -> AsyncThrowingStream<[Track], any Error> {
        stream((0..<20).map { .stub("\($0)") })
    }

    func createPlaylist(named name: String, description: String, tracks: [Track]) async throws -> CreatedPlaylist {
        try await Task.sleep(for: createDelay)
        if createStalls {
            // Ignores cancellation, like a system call that never returns.
            await withUnsafeContinuation { (continuation: UnsafeContinuation<Void, Never>) in
                DispatchQueue.global().asyncAfter(deadline: .now() + 2) { continuation.resume() }
            }
        }
        if createFails { throw URLError(.timedOut) }
        names.withLock { $0.append(name) }
        return CreatedPlaylist(name: name, songCount: tracks.count, url: nil)
    }

    func play(_ track: Track) async throws { try await Task.sleep(for: songLength) }
}
