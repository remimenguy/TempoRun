import Testing
@testable import TempoRunKit

@Suite("Cadence and run plan")
struct CadenceTests {
    @Test("Cadence stays within the supported range", arguments: [(120, 140), (140, 140), (165, 165), (190, 190), (250, 190)])
    func clamps(input: Int, expected: Int) {
        #expect(Cadence(input).stepsPerMinute == expected)
    }

    @Test("Effort follows the cadence", arguments: [(140, Effort.easy), (157, .easy), (158, .steady), (171, .steady), (172, .fast), (190, .fast)])
    func effort(input: Int, expected: Effort) {
        #expect(Cadence(input).effort == expected)
    }

    @Test("The default plan is a 35 minute steady run")
    func defaultPlan() {
        let plan = RunPlan()
        #expect(plan.playlistName == "Steady run 165")
        #expect(plan.targetDuration == 35 * 60)
        #expect(!plan.sources.isEmpty)
    }

    @Test("Run length stays between 15 and 180 minutes")
    func minutesClamp() {
        var plan = RunPlan(minutes: 5)
        #expect(plan.minutes == 15)
        plan.minutes = 500
        #expect(plan.minutes == 180)
    }

    @Test("Toggling a source adds it, then removes it")
    func toggle() {
        var plan = RunPlan(sources: [.pop])
        plan.toggle(.rock)
        #expect(plan.sources == [.pop, .rock])
        plan.toggle(.pop)
        #expect(plan.sources == [.rock])
    }
}
