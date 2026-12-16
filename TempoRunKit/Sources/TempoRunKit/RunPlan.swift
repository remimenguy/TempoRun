import Foundation

/// Where candidate songs come from.
public enum MusicSource: String, CaseIterable, Codable, Identifiable, Sendable {
    case pop, rock, hipHop, electronic, rnb, latin, afrobeats, library

    public var id: Self { self }

    public var title: String {
        switch self {
        case .pop: "Pop"
        case .rock: "Rock"
        case .hipHop: "Hip-hop"
        case .electronic: "Electronic"
        case .rnb: "R&B"
        case .latin: "Latin"
        case .afrobeats: "Afrobeats"
        case .library: "My library"
        }
    }
}

/// What the runner asked for.
public struct RunPlan: Equatable, Codable, Sendable {
    public static let supportedMinutes = 15...180
    public static let minuteStep = 5

    public var cadence: Cadence
    public private(set) var sources: [MusicSource]
    public var minutes: Int {
        didSet { minutes = Self.clamped(minutes) }
    }

    public init(cadence: Cadence = Cadence(165), sources: [MusicSource] = [.pop, .rock], minutes: Int = 35) {
        self.cadence = cadence
        self.sources = sources
        self.minutes = Self.clamped(minutes)
    }

    public var targetDuration: TimeInterval { TimeInterval(minutes * 60) }

    public var playlistName: String { "\(cadence.effort.title) \(cadence.stepsPerMinute)" }

    public mutating func toggle(_ source: MusicSource) {
        if let index = sources.firstIndex(of: source) {
            sources.remove(at: index)
        } else {
            sources.append(source)
        }
    }

    private static func clamped(_ minutes: Int) -> Int {
        min(max(minutes, supportedMinutes.lowerBound), supportedMinutes.upperBound)
    }
}
