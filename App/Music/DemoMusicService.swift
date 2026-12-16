#if DEBUG
import Foundation
import TempoRunKit

/// Stands in for Apple Music in the simulator and in UI tests, where no one is signed in.
///
/// Launch with `-live` to use Apple Music in the simulator, or `-demo` to use this on a device.
struct DemoMusicService: MusicService {
    static var isRequested: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        #if targetEnvironment(simulator)
        return !arguments.contains("-live")
        #else
        return arguments.contains("-demo")
        #endif
    }

    func requestAccess() async throws {}

    func candidates(for plan: RunPlan) -> AsyncThrowingStream<[Track], any Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(DemoSong.all.map(\.track))
            continuation.finish()
        }
    }

    func createPlaylist(named name: String, description: String, tracks: [Track]) async throws -> CreatedPlaylist {
        try await Task.sleep(for: .milliseconds(600))
        return CreatedPlaylist(name: name, songCount: tracks.count, url: nil)
    }

    func play(_ track: Track) async throws { try await Task.sleep(for: .seconds(30)) }
}

/// Launch with `-slow` to have time to cancel a search.
struct DemoTempoAnalyzer: TempoAnalyzing {
    private let delay: Duration = ProcessInfo.processInfo.arguments.contains("-slow") ? .seconds(10) : .milliseconds(250)

    func beatsPerMinute(of track: Track) async throws -> Double? {
        try await Task.sleep(for: delay)
        return DemoSong.all.first { $0.title == track.title }?.tempo
    }
}

/// Real songs with the tempo MusicUnderstanding measured from their previews.
private struct DemoSong {
    let title: String
    let artist: String
    let tempo: Double
    let seconds: TimeInterval

    var track: Track {
        Track(id: title, title: title, artist: artist, duration: seconds, previewURL: URL(string: "https://example.com/preview.m4a"))
    }

    static let all = [
        DemoSong(title: "Wake Me Up Before You Go-Go", artist: "Wham!", tempo: 163, seconds: 231),
        DemoSong(title: "Levels", artist: "Avicii", tempo: 126, seconds: 199),
        DemoSong(title: "Runaway Baby", artist: "Bruno Mars", tempo: 164, seconds: 148),
        DemoSong(title: "Ça Plane Pour Moi", artist: "Plastic Bertrand", tempo: 165.6, seconds: 180),
        DemoSong(title: "Uptown Funk", artist: "Mark Ronson", tempo: 115, seconds: 270),
        DemoSong(title: "good 4 u", artist: "Olivia Rodrigo", tempo: 83, seconds: 178),
        DemoSong(title: "Take On Me", artist: "a-ha", tempo: 169, seconds: 225),
        DemoSong(title: "Dog Days Are Over", artist: "Florence + the Machine", tempo: 150, seconds: 252),
        DemoSong(title: "Blinding Lights", artist: "The Weeknd", tempo: 171, seconds: 200),
        DemoSong(title: "Happy", artist: "Pharrell Williams", tempo: 160, seconds: 233),
        DemoSong(title: "Mr. Brightside", artist: "The Killers", tempo: 147.9, seconds: 222),
        DemoSong(title: "Shake It Off", artist: "Taylor Swift", tempo: 80, seconds: 219),
        DemoSong(title: "Hey Ya!", artist: "OutKast", tempo: 159, seconds: 235),
        DemoSong(title: "Maniac", artist: "Michael Sembello", tempo: 159.2, seconds: 244),
        DemoSong(title: "As It Was", artist: "Harry Styles", tempo: 174, seconds: 167),
        DemoSong(title: "I'm Still Standing", artist: "Elton John", tempo: 177.3, seconds: 183),
        DemoSong(title: "Footloose", artist: "Kenny Loggins", tempo: 174, seconds: 226),
        DemoSong(title: "Baddadan", artist: "Chase & Status", tempo: 175, seconds: 213)
    ]
}
#endif
