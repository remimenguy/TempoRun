import Foundation

/// Measures the tempo of a song.
public protocol TempoAnalyzing: Sendable {
    /// Returns `nil` when the song has no clear beat. Throws when it could not be measured.
    func beatsPerMinute(of track: Track) async throws -> Double?
}

/// A song that fits the run, with the step rate it supports.
public struct MatchedSong: Identifiable, Hashable, Sendable {
    public let track: Track
    public let stepsPerMinute: Int

    public var id: String { track.id }

    public init(track: Track, stepsPerMinute: Int) {
        self.track = track
        self.stepsPerMinute = stepsPerMinute
    }
}

public struct BuiltPlaylist: Equatable, Sendable {
    public var songs: [MatchedSong]
    public let targetDuration: TimeInterval
    /// True when the search stopped early because songs could no longer be measured.
    public let wasInterrupted: Bool

    public init(songs: [MatchedSong], targetDuration: TimeInterval, wasInterrupted: Bool = false) {
        self.songs = songs
        self.targetDuration = targetDuration
        self.wasInterrupted = wasInterrupted
    }

    public var duration: TimeInterval { songs.reduce(0) { $0 + $1.track.duration } }

    /// Whole minutes between the songs and the planned run, rounded the way they are shown.
    public var missingMinutes: Int {
        max(0, Int((targetDuration / 60).rounded()) - Int((duration / 60).rounded()))
    }

    /// False when too few songs fit. The app tells the runner instead of padding the playlist.
    public var coversRun: Bool { missingMinutes == 0 }
}

public struct BuildProgress: Equatable, Sendable {
    public let checkedSongs: Int
    public let foundSongs: Int
    public let foundDuration: TimeInterval
    public let targetDuration: TimeInterval

    public var fraction: Double { min(1, foundDuration / targetDuration) }

    public init(checkedSongs: Int = 0, foundSongs: Int = 0, foundDuration: TimeInterval = 0, targetDuration: TimeInterval) {
        self.checkedSongs = checkedSongs
        self.foundSongs = foundSongs
        self.foundDuration = foundDuration
        self.targetDuration = targetDuration
    }
}

public enum PlaylistBuilderError: Error, Equatable {
    /// Songs were found but none could be measured, usually because the phone is offline.
    case analysisUnavailable
}

/// Picks songs that fit a run from a stream of candidates.
public struct PlaylistBuilder: Sendable {
    public struct Limits: Sendable {
        public var checkedSongs: Int
        public var songsPerArtist: Int
        public var concurrency: Int
        /// Failures in a row before the search stops, because the phone is probably offline.
        public var consecutiveFailures: Int

        public init(checkedSongs: Int = 400, songsPerArtist: Int = 2, concurrency: Int = 4, consecutiveFailures: Int = 10) {
            self.checkedSongs = checkedSongs
            self.songsPerArtist = songsPerArtist
            self.concurrency = concurrency
            self.consecutiveFailures = consecutiveFailures
        }
    }

    private let analyzer: any TempoAnalyzing
    private let matcher: TempoMatcher
    private let limits: Limits

    public init(analyzer: any TempoAnalyzing, matcher: TempoMatcher = TempoMatcher(), limits: Limits = Limits()) {
        self.analyzer = analyzer
        self.matcher = matcher
        self.limits = limits
    }

    /// Checks candidates until the songs cover the run, the limit is reached, or candidates run out.
    public func build(
        plan: RunPlan,
        candidates: AsyncThrowingStream<[Track], any Error>,
        onProgress: @Sendable (BuildProgress) async -> Void
    ) async throws -> BuiltPlaylist {
        var selection = Selection(plan: plan, matcher: matcher, limits: limits)
        for try await batch in candidates {
            try await check(batch, into: &selection, onProgress: onProgress)
            if selection.isFinished { break }
        }
        try Task.checkCancellation()
        let playlist = selection.playlist
        if playlist.songs.isEmpty, selection.cannotMeasure { throw PlaylistBuilderError.analysisUnavailable }
        return playlist
    }

    private func check(
        _ batch: [Track],
        into selection: inout Selection,
        onProgress: @Sendable (BuildProgress) async -> Void
    ) async throws {
        try await withThrowingTaskGroup(of: Measurement.self) { group in
            var remaining = batch[...]

            func startNext() {
                while let track = remaining.popFirst() {
                    guard let order = selection.admit(track) else { continue }
                    group.addTask { [analyzer] in
                        do {
                            return Measurement(track: track, order: order, result: .success(try await analyzer.beatsPerMinute(of: track)))
                        } catch {
                            return Measurement(track: track, order: order, result: .failure(error))
                        }
                    }
                    return
                }
            }

            for _ in 0..<limits.concurrency { startNext() }
            while let measurement = try await group.next() {
                try Task.checkCancellation()
                selection.record(measurement)
                await onProgress(selection.progress)
                if selection.isCovered || selection.isInterrupted {
                    group.cancelAll()
                    return
                }
                startNext()
            }
        }
    }
}

private struct Measurement: Sendable {
    let track: Track
    let order: Int
    let result: Result<Double?, any Error>
}

/// The state of one search: what was checked, what was kept, and why to stop.
private struct Selection {
    private let plan: RunPlan
    private let matcher: TempoMatcher
    private let limits: PlaylistBuilder.Limits

    private var kept: [(order: Int, song: MatchedSong)] = []
    private var seenSongs: Set<String> = []
    private var songsByArtist: [String: Int] = [:]
    private var admitted = 0
    private var checked = 0
    private var measured = 0
    private var failuresInARow = 0

    init(plan: RunPlan, matcher: TempoMatcher, limits: PlaylistBuilder.Limits) {
        self.plan = plan
        self.matcher = matcher
        self.limits = limits
    }

    private var keptDuration: TimeInterval { kept.reduce(0) { $0 + $1.song.track.duration } }

    var isCovered: Bool { keptDuration >= plan.targetDuration }
    var isInterrupted: Bool { failuresInARow >= limits.consecutiveFailures }
    var isFinished: Bool { isCovered || isInterrupted || admitted >= limits.checkedSongs }
    var cannotMeasure: Bool { isInterrupted || (checked > 0 && measured == 0) }

    var progress: BuildProgress {
        BuildProgress(checkedSongs: checked, foundSongs: kept.count, foundDuration: keptDuration, targetDuration: plan.targetDuration)
    }

    /// Songs in the order they were offered, whatever order their measurements finished in.
    var playlist: BuiltPlaylist {
        BuiltPlaylist(
            songs: kept.sorted { $0.order < $1.order }.map(\.song),
            targetDuration: plan.targetDuration,
            wasInterrupted: isInterrupted && !isCovered
        )
    }

    /// Returns the song's position in the search, or `nil` when it should not be measured.
    mutating func admit(_ track: Track) -> Int? {
        guard admitted < limits.checkedSongs,
              track.previewURL != nil,
              track.duration > 0,
              songsByArtist[track.artistKey, default: 0] < limits.songsPerArtist,
              seenSongs.insert(track.songKey).inserted
        else { return nil }
        admitted += 1
        return admitted
    }

    mutating func record(_ measurement: Measurement) {
        checked += 1
        guard case .success(let tempo) = measurement.result else {
            failuresInARow += 1
            return
        }
        measured += 1
        failuresInARow = 0

        let artist = measurement.track.artistKey
        guard let tempo,
              let steps = matcher.stepsPerMinute(forBeatsPerMinute: tempo, cadence: plan.cadence),
              songsByArtist[artist, default: 0] < limits.songsPerArtist
        else { return }
        songsByArtist[artist, default: 0] += 1
        kept.append((measurement.order, MatchedSong(track: measurement.track, stepsPerMinute: steps)))
    }
}
