import Foundation
import Observation

/// Drives the app: plan a run, search for songs, review them, create the playlist.
@MainActor
@Observable
public final class RunModel {
    public enum Phase: Equatable {
        case setup
        case searching(BuildProgress)
        case review
        case creating
        case created(CreatedPlaylist)
    }

    public var plan: RunPlan {
        didSet { savePlan() }
    }
    public private(set) var phase = Phase.setup
    public private(set) var playlist: BuiltPlaylist?
    public var playlistName = ""
    public var problem: RunProblem?
    public private(set) var playingSongID: MatchedSong.ID?

    private let music: any MusicService
    private let builder: PlaylistBuilder
    private let cache: TempoCache?
    private let defaults: UserDefaults
    private let creationTimeout: Duration
    @ObservationIgnored private(set) var search: Task<Void, Never>?
    @ObservationIgnored private(set) var playback: Task<Void, Never>?

    private static let planKey = "runPlan"

    /// - Parameters:
    ///   - cache: Saved after each search so the next one is faster.
    ///   - creationTimeout: How long to wait for Apple Music before giving the songs back.
    public init(
        music: any MusicService,
        analyzer: any TempoAnalyzing,
        cache: TempoCache? = nil,
        defaults: UserDefaults = .standard,
        creationTimeout: Duration = .seconds(30)
    ) {
        self.creationTimeout = creationTimeout
        self.music = music
        self.cache = cache
        self.defaults = defaults
        builder = PlaylistBuilder(analyzer: analyzer)
        plan = defaults.data(forKey: Self.planKey).flatMap { try? JSONDecoder().decode(RunPlan.self, from: $0) } ?? RunPlan()
    }

    // MARK: Searching

    public var canSearch: Bool { phase == .setup && !plan.sources.isEmpty }

    public func findSongs() {
        guard canSearch else { return }
        let plan = plan
        problem = nil
        phase = .searching(BuildProgress(targetDuration: plan.targetDuration))
        search = Task { await runSearch(for: plan) }
    }

    /// Starts a new playlist straight away, whatever screen is showing. The Home Screen quick
    /// action and the widget use it. A cadence or length, when given, replaces the plan's; the
    /// music sources stay the runner's own. A playlist being saved in Apple Music is never cut off.
    public func startNewPlaylist(cadence: Cadence? = nil, minutes: Int? = nil) {
        guard phase != .creating else { return }
        startOver()
        if let cadence { plan.cadence = cadence }
        if let minutes { plan.minutes = minutes }
        findSongs()
    }

    public func cancelSearch() {
        guard case .searching = phase else { return }
        search?.cancel()
        phase = .setup
    }

    private func runSearch(for plan: RunPlan) async {
        do {
            try await music.requestAccess()
            let result = try await builder.build(plan: plan, candidates: music.candidates(for: plan)) { [weak self] progress in
                await self?.show(progress)
            }
            await cache?.save()
            // A cancelled search must not replace what the runner is looking at now.
            guard !Task.isCancelled else { return }
            if result.songs.isEmpty {
                fail(.noSongs, returningTo: .setup)
            } else {
                playlist = result
                playlistName = plan.playlistName
                phase = .review
            }
        } catch {
            await cache?.save()
            guard !Task.isCancelled else { return }
            fail(RunProblem(searchError: error), returningTo: .setup)
        }
    }

    private func show(_ progress: BuildProgress) {
        guard !Task.isCancelled, case .searching = phase else { return }
        phase = .searching(progress)
    }

    // MARK: Reviewing

    public func remove(_ song: MatchedSong) {
        guard phase == .review else { return }
        if playingSongID == song.id { stopPlaying() }
        playlist?.songs.removeAll { $0.id == song.id }
        if playlist?.songs.isEmpty == true { startOver() }
    }

    public func togglePlaying(_ song: MatchedSong) {
        let wasPlaying = playingSongID == song.id
        stopPlaying()
        guard !wasPlaying else { return }
        playingSongID = song.id
        playback = Task {
            do {
                try await music.play(song.track)
            } catch {
                guard !Task.isCancelled else { return }
                problem = .cannotPlay
            }
            guard !Task.isCancelled else { return }
            playingSongID = nil
        }
    }

    public func stopPlaying() {
        playback?.cancel()
        playback = nil
        playingSongID = nil
    }

    // MARK: Creating

    public func createPlaylist() async {
        // Leaving the review phase first means a second tap does nothing.
        guard phase == .review, let playlist else { return }
        stopPlaying()
        problem = nil
        phase = .creating

        let typedName = playlistName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = typedName.isEmpty ? plan.playlistName : typedName
        let description = "\(plan.cadence.stepsPerMinute) steps per minute. Made with TempoRun."
        let tracks = playlist.songs.map(\.track)
        do {
            let created = try await withTimeout(creationTimeout) { [music] in
                try await music.createPlaylist(named: name, description: description, tracks: tracks)
            }
            phase = .created(created)
        } catch {
            fail(.playlistNotCreated, returningTo: .review)
        }
    }

    /// Goes back to planning. The plan itself is kept.
    public func startOver() {
        guard phase != .creating else { return }
        search?.cancel()
        stopPlaying()
        playlist = nil
        phase = .setup
    }

    private func fail(_ problem: RunProblem, returningTo phase: Phase) {
        self.problem = problem
        self.phase = phase
    }

    private func savePlan() {
        guard let data = try? JSONEncoder().encode(plan) else { return }
        defaults.set(data, forKey: Self.planKey)
    }
}
