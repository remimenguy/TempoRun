import Foundation

/// Something the runner needs to know about, with the way to fix it.
public enum RunProblem: Equatable, Sendable {
    case accessDenied
    case accessRestricted
    case subscriptionNeeded
    case syncLibraryOff
    case accountNeedsAttention
    case appNotAccepted
    case offline
    case searchFailed
    case noSongs
    case playlistNotCreated
    case cannotPlay

    init(searchError: any Error) {
        self = switch searchError {
        case MusicAccessError.denied: .accessDenied
        case MusicAccessError.subscriptionNeeded: .subscriptionNeeded
        case MusicAccessError.syncLibraryOff: .syncLibraryOff
        case MusicAccessError.restricted: .accessRestricted
        case MusicAccessError.accountNeedsAttention: .accountNeedsAttention
        case MusicAccessError.appNotAccepted: .appNotAccepted
        case PlaylistBuilderError.analysisUnavailable, is URLError: .offline
        default: .searchFailed
        }
    }

    public var title: String {
        switch self {
        case .accessDenied: "TempoRun can't use Apple Music"
        case .subscriptionNeeded: "Apple Music subscription needed"
        case .syncLibraryOff: "Sync Library is off"
        case .accessRestricted: "Apple Music is restricted"
        case .accountNeedsAttention: "Apple Music needs your attention"
        case .appNotAccepted: "Apple Music didn't accept TempoRun"
        case .offline: "Songs couldn't be checked"
        case .searchFailed: "Apple Music didn't respond"
        case .noSongs: "No songs fit this run"
        case .playlistNotCreated: "The playlist wasn't created"
        case .cannotPlay: "This song can't play"
        }
    }

    public var message: String {
        switch self {
        case .accessDenied: "Allow access to Media & Apple Music in Settings, then search again."
        case .subscriptionNeeded: "TempoRun creates playlists in your Apple Music library, which needs an active subscription."
        case .syncLibraryOff: "Turn on Sync Library in Settings, under Apps, then Music. New playlists are saved there."
        case .accessRestricted: "Allow Media & Apple Music under Screen Time in Settings, then search again."
        case .accountNeedsAttention: "Open the Music app, sign in and accept any new terms, then search again."
        case .appNotAccepted: "The problem is with the app, not your account. Try again later."
        case .offline: "Check your internet connection, then search again."
        case .searchFailed: "Wait a moment, then search again."
        case .noSongs: "Add more music or move the cadence a little, then search again."
        case .playlistNotCreated: "Your songs are still here. Look in the Music app before you try again, in case the playlist was saved."
        case .cannotPlay: "Try another song. You can still add this one to the playlist."
        }
    }

    /// Whether the fix is in TempoRun's page in Settings.
    public var opensSettings: Bool { self == .accessDenied }
}
