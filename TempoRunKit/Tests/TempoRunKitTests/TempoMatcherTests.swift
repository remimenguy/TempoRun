import Testing
@testable import TempoRunKit

@Suite("Tempo matching at 165 steps per minute")
struct TempoMatcherTests {
    private let matcher = TempoMatcher()
    private let cadence = Cadence(165)

    @Test("Songs at the cadence, or at half of it, fit", arguments: [(163.0, 163), (165.4, 165), (171.0, 171), (83.0, 166), (82.5, 165)])
    func fits(tempo: Double, expected: Int) {
        #expect(matcher.stepsPerMinute(forBeatsPerMinute: tempo, cadence: cadence) == expected)
    }

    @Test("Songs outside the tolerance do not fit", arguments: [158.0, 172.0, 120.0, 78.0, 330.0, 0.0, -165.0, .nan, .infinity])
    func rejects(tempo: Double) {
        #expect(matcher.stepsPerMinute(forBeatsPerMinute: tempo, cadence: cadence) == nil)
    }
}
