/// Decides whether a song's tempo fits a running cadence.
public struct TempoMatcher: Sendable {
    /// Largest accepted gap between the song and the cadence, as a share of the cadence.
    public var tolerance: Double

    public init(tolerance: Double = 0.04) {
        self.tolerance = tolerance
    }

    /// The step rate the song supports, or `nil` when it does not fit.
    ///
    /// Slow songs also fit at twice their tempo: the runner takes two steps per beat.
    public func stepsPerMinute(forBeatsPerMinute tempo: Double, cadence: Cadence) -> Int? {
        guard tempo.isFinite, tempo > 0 else { return nil }
        let target = Double(cadence.stepsPerMinute)
        return [tempo, tempo * 2]
            .filter { abs($0 - target) <= target * tolerance }
            .min { abs($0 - target) < abs($1 - target) }
            .map { Int($0.rounded()) }
    }
}
