import AVFAudio
import Foundation
import Synchronization
import Testing
@testable import TempoRunKit

@Suite("Preview tempo analyzer")
struct PreviewTempoAnalyzerTests {
    @Test("Measures a drum loop and deletes the preview", arguments: [140.0, 165.0, 180.0])
    func measuresDrumLoop(tempo: Double) async throws {
        let file = try DrumLoop.write(beatsPerMinute: tempo)
        let analyzer = PreviewTempoAnalyzer(cache: TempoCache()) { _ in file }

        let measured = try #require(try await analyzer.beatsPerMinute(of: .stub("loop")))

        // Half tempo is an equally valid reading, and the matcher accepts both.
        #expect(min(abs(measured - tempo), abs(measured * 2 - tempo)) < 1.5)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test("Deletes the preview even when it cannot be read")
    func deletesUnreadablePreview() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).m4a")
        try Data("not audio".utf8).write(to: file)
        let analyzer = PreviewTempoAnalyzer(cache: TempoCache()) { _ in file }

        await #expect(throws: (any Error).self) { try await analyzer.beatsPerMinute(of: .stub("broken")) }
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test("Uses a remembered tempo instead of downloading")
    func usesCache() async throws {
        let cache = TempoCache()
        await cache.store(171, for: "known")
        await cache.store(nil, for: "no beat")
        let analyzer = PreviewTempoAnalyzer(cache: cache) { _ in
            Issue.record("A remembered song must not be downloaded")
            throw URLError(.notConnectedToInternet)
        }
        #expect(try await analyzer.beatsPerMinute(of: .stub("known")) == 171)
        #expect(try await analyzer.beatsPerMinute(of: .stub("no beat")) == nil)
    }

    @Test("A cancelled measurement is not remembered as having no beat")
    func cancelledMeasurement() async throws {
        let file = try DrumLoop.write(beatsPerMinute: 165)
        let cache = TempoCache()
        let analyzer = PreviewTempoAnalyzer(cache: cache) { _ in
            // Cancel between the download and the analysis, as a finished search does.
            withUnsafeCurrentTask { $0?.cancel() }
            return file
        }
        let task = Task { try await analyzer.beatsPerMinute(of: .stub("a")) }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await cache.entry(for: "a") == nil)
    }

    @Test("A failed download is not remembered")
    func failedDownload() async {
        let cache = TempoCache()
        let analyzer = PreviewTempoAnalyzer(cache: cache) { _ in throw URLError(.notConnectedToInternet) }
        await #expect(throws: URLError.self) { try await analyzer.beatsPerMinute(of: .stub("a")) }
        #expect(await cache.entry(for: "a") == nil)
    }
}

@Suite("Tempo cache")
struct TempoCacheTests {
    private let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID())/tempos.json")

    @Test("Remembers tempos between launches")
    func persists() async {
        let cache = TempoCache(fileURL: file)
        await cache.store(165.5, for: "a")
        await cache.store(nil, for: "b")
        await cache.save()

        let reloaded = TempoCache(fileURL: file)
        #expect(await reloaded.entry(for: "a") == .tempo(165.5))
        #expect(await reloaded.entry(for: "b") == .noBeat)
        #expect(await reloaded.entry(for: "c") == nil)
    }

    @Test("Starts empty when the file is damaged")
    func damagedFile() async throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{oops".utf8).write(to: file)
        let cache = TempoCache(fileURL: file)
        #expect(await cache.entry(for: "a") == nil)
        await cache.store(150, for: "a")
        await cache.save()
        #expect(await TempoCache(fileURL: file).entry(for: "a") == .tempo(150))
    }
}

/// Writes 30 seconds of kick, snare, hi-hat and bass at an exact tempo.
enum DrumLoop {
    static func write(beatsPerMinute: Double) throws -> URL {
        let rate = 44_100.0
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
        let frames = AVAudioFrameCount(rate * 30)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        let samples = try #require(buffer.floatChannelData?[0])
        let beat = 60 / beatsPerMinute
        var noise = SystemRandomNumberGenerator()

        for frame in 0..<Int(frames) {
            let time = Double(frame) / rate
            let beatIndex = Int(time / beat)
            let sinceBeat = time - Double(beatIndex) * beat
            let sinceHalf = time.truncatingRemainder(dividingBy: beat / 2)
            let hiss = Double.random(in: -1...1, using: &noise)
            let kick = sin(2 * .pi * (50 + 90 * exp(-sinceBeat * 40)) * sinceBeat) * exp(-sinceBeat * 14)
            let snare = beatIndex % 2 == 1 ? hiss * exp(-sinceBeat * 22) * 0.5 : 0
            let hat = hiss * exp(-sinceHalf * 90) * 0.2
            let note = [55.0, 55, 65.4, 73.4][(beatIndex / 4) % 4]
            let bass = sin(2 * .pi * note * time) * exp(-sinceHalf * 6) * 0.25
            samples[frame] = Float((kick * 0.7 + snare + hat + bass) * 0.6)
        }

        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).wav")
        try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
        return url
    }
}
