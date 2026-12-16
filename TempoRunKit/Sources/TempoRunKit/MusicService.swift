import Foundation

/// The parts of Apple Music that TempoRun uses.
///
/// The app talks to MusicKit through this protocol, so tests, previews and the simulator
/// can run without an Apple Music account.
public protocol MusicService: Sendable {
    /// Asks for permission if needed. Throws `MusicAccessError` when playlists cannot be created.
    func requestAccess() async throws

    /// Songs to check for a run, in batches, best candidates first.
    func candidates(for plan: RunPlan) -> AsyncThrowingStream<[Track], any Error>

    /// Creates a playlist in the runner's library.
    func createPlaylist(named name: String, description: String, tracks: [Track]) async throws -> CreatedPlaylist

    /// Plays a song and returns when it ends. Cancelling the task stops the music.
    func play(_ track: Track) async throws
}

public enum MusicAccessError: Error, Equatable {
    case denied
    /// Blocked by Screen Time or a device profile.
    case restricted
    case subscriptionNeeded
    case syncLibraryOff
    /// Signed out, or new terms are waiting in the Music app.
    case accountNeedsAttention
    /// Apple Music refused the app itself, for example because MusicKit is not enabled for it.
    case appNotAccepted
}

public struct CreatedPlaylist: Equatable, Sendable {
    public let name: String
    public let songCount: Int
    public let url: URL?

    public init(name: String, songCount: Int, url: URL?) {
        self.name = name
        self.songCount = songCount
        self.url = url
    }
}
