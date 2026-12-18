import Foundation

/// The link that starts a new playlist, for example `temporun://new-playlist?cadence=172&minutes=20`.
///
/// The widget opens it, and the Home Screen quick action becomes one. Both values are optional:
/// without them the app keeps the runner's last plan. The app clamps them to the ranges it supports.
/// This file is compiled into the app and into the widget.
struct NewPlaylistLink: Equatable {
    static let scheme = "temporun"
    private static let host = "new-playlist"

    var cadence: Int?
    var minutes: Int?

    init(cadence: Int? = nil, minutes: Int? = nil) {
        self.cadence = cadence
        self.minutes = minutes
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme, url.host() == Self.host else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> Int? { items.first { $0.name == name }?.value.flatMap { Int($0) } }
        cadence = value("cadence")
        minutes = value("minutes")
    }

    var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = Self.host
        let items = [
            cadence.map { URLQueryItem(name: "cadence", value: String($0)) },
            minutes.map { URLQueryItem(name: "minutes", value: String($0)) },
        ].compactMap { $0 }
        components.queryItems = items.isEmpty ? nil : items
        return components.url!
    }
}
