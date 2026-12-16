import AVFAudio
import Foundation
import Testing
@testable import TempoRunKit

@Suite("Audio excerpt")
struct AudioExcerptTests {
    @Test("Keeps the requested length")
    func length() throws {
        let loop = try DrumLoop.write(beatsPerMinute: 165)
        defer { try? FileManager.default.removeItem(at: loop) }
        let excerpt = try #require(try AudioExcerpt.middle(of: loop, seconds: 15))
        defer { try? FileManager.default.removeItem(at: excerpt) }

        let file = try AVAudioFile(forReading: excerpt)
        // Audio is read in blocks, so the last one can be missing.
        #expect(abs(Double(file.length) / file.fileFormat.sampleRate - 15) < 0.1)
    }

    @Test("Leaves short audio alone")
    func shortAudio() throws {
        let loop = try DrumLoop.write(beatsPerMinute: 165)
        defer { try? FileManager.default.removeItem(at: loop) }
        #expect(try AudioExcerpt.middle(of: loop, seconds: 45) == nil)
    }
}
