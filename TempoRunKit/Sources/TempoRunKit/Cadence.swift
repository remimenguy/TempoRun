/// A running cadence in steps per minute, always within the supported range.
public struct Cadence: Hashable, Sendable, Codable {
    public static let supported = 140...190

    public let stepsPerMinute: Int

    public init(_ stepsPerMinute: Int) {
        self.stepsPerMinute = min(max(stepsPerMinute, Self.supported.lowerBound), Self.supported.upperBound)
    }

    public init(from decoder: any Decoder) throws {
        self.init(try decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(stepsPerMinute)
    }

    public var effort: Effort {
        switch stepsPerMinute {
        case ..<158: .easy
        case ..<172: .steady
        default: .fast
        }
    }
}

public enum Effort: Sendable {
    case easy, steady, fast

    public var title: String {
        switch self {
        case .easy: "Easy run"
        case .steady: "Steady run"
        case .fast: "Fast run"
        }
    }
}
