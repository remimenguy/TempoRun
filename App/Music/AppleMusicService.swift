import Foundation
import MusicKit
import Synchronization
import TempoRunKit

/// Talks to Apple Music through MusicKit.
///
/// MusicKit signs its own requests for the app's bundle ID, so there is no key or token here.
final class AppleMusicService: MusicService {
    /// MusicKit needs its own song values back to create a playlist or play a song.
    private let songs = Mutex<[String: Song]>([:])
    @MainActor private var currentPlayback: UUID?

    // MARK: Access

    func requestAccess() async throws {
        switch await MusicAuthorization.request() {
        case .authorized: break
        case .restricted: throw MusicAccessError.restricted
        default: throw MusicAccessError.denied
        }
        let subscription: MusicSubscription
        do {
            subscription = try await MusicSubscription.current
        } catch {
            throw MusicAccessError(musicKitError: error) ?? error
        }
        guard subscription.canPlayCatalogContent else { throw MusicAccessError.subscriptionNeeded }
        guard subscription.hasCloudLibraryEnabled else { throw MusicAccessError.syncLibraryOff }
    }

    // MARK: Candidates

    func candidates(for plan: RunPlan) -> AsyncThrowingStream<[TempoRunKit.Track], any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await sendCandidates(from: plan.sources.map(CandidatePool.init), to: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: MusicAccessError(musicKitError: error) ?? error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Sends one mixed batch per round, so every source gets a fair share of the checks.
    private func sendCandidates(
        from pools: [CandidatePool],
        to continuation: AsyncThrowingStream<[TempoRunKit.Track], any Error>.Continuation
    ) async throws {
        var hasSongs = false
        var lastError: (any Error)?
        for round in 0..<CandidatePool.rounds {
            let results = await withTaskGroup(of: (Int, Result<[Song], any Error>).self) { group in
                for (index, pool) in pools.enumerated() {
                    group.addTask {
                        do { return (index, .success(try await pool.songs(inRound: round))) }
                        catch { return (index, .failure(error)) }
                    }
                }
                return await group.reduce(into: [:]) { $0[$1.0] = $1.1 }
            }
            try Task.checkCancellation()

            // One source failing is fine as long as another one answers.
            let batches = pools.indices.map { index -> [TempoRunKit.Track] in
                switch results[index] {
                case .success(let songs): return songs.shuffled().compactMap(remember)
                case .failure(let error): lastError = error; return []
                case nil: return []
                }
            }
            let batch = interleaved(batches)
            if !batch.isEmpty {
                hasSongs = true
                continuation.yield(batch)
            }
            // Later rounds would fail the same way, so report the problem now.
            if !hasSongs, let lastError { throw lastError }
        }
    }

    /// Keeps the MusicKit song for later and returns the app's own version of it.
    private func remember(_ song: Song) -> TempoRunKit.Track? {
        guard song.playParameters != nil, let duration = song.duration else { return nil }
        songs.withLock { $0[song.id.rawValue] = song }
        return TempoRunKit.Track(
            id: song.id.rawValue,
            title: song.title,
            artist: song.artistName,
            duration: duration,
            previewURL: song.previewAssets?.first?.url,
            artworkURL: song.artwork?.url(width: 144, height: 144)
        )
    }

    // MARK: Playlist

    func createPlaylist(named name: String, description: String, tracks: [TempoRunKit.Track]) async throws -> CreatedPlaylist {
        let items = songs.withLock { songs in tracks.compactMap { songs[$0.id] } }
        guard !items.isEmpty else { throw CocoaError(.fileNoSuchFile) }
        let playlist = try await MusicLibrary.shared.createPlaylist(name: name, description: description, items: items)
        return CreatedPlaylist(name: name, songCount: items.count, url: playlist.url)
    }

    // MARK: Playback

    @MainActor
    func play(_ track: TempoRunKit.Track) async throws {
        try Task.checkCancellation()
        guard let song = songs.withLock({ $0[track.id] }) else { return }
        let player = ApplicationMusicPlayer.shared
        let playback = UUID()
        currentPlayback = playback
        defer {
            // A newer song may already be playing. Only stop our own.
            if currentPlayback == playback {
                player.stop()
                currentPlayback = nil
            }
        }
        player.queue = [song]
        try await player.play()

        // On a slow connection the song starts well after `play()` returns.
        let deadline = ContinuousClock.now + .seconds(15)
        while player.state.playbackStatus != .playing {
            guard ContinuousClock.now < deadline else { throw URLError(.timedOut) }
            try await Task.sleep(for: .milliseconds(250))
        }

        // The status can dip for a moment while playing, so wait for two idle reads.
        var idleReads = 0
        while idleReads < 2 {
            try await Task.sleep(for: .milliseconds(500))
            idleReads = player.state.playbackStatus == .playing ? 0 : idleReads + 1
        }
    }
}

private extension MusicAccessError {
    /// Recognises MusicKit errors that waiting or searching again will not fix.
    init?(musicKitError error: any Error) {
        switch error {
        case MusicTokenRequestError.permissionDenied, MusicSubscription.Error.permissionDenied:
            self = .denied
        case MusicTokenRequestError.userNotSignedIn,
             MusicTokenRequestError.userTokenRevoked,
             MusicTokenRequestError.privacyAcknowledgementRequired,
             MusicSubscription.Error.privacyAcknowledgementRequired:
            self = .accountNeedsAttention
        case MusicTokenRequestError.developerTokenRequestFailed:
            self = .appNotAccepted
        default:
            return nil
        }
    }
}
