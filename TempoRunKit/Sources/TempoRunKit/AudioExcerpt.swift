import AVFAudio
import Foundation

/// Cuts the middle out of an audio file, because measuring less audio is faster.
enum AudioExcerpt {
    /// Writes the excerpt to a temporary file that the caller deletes.
    /// Returns `nil` when the audio is already short enough.
    static func middle(of file: URL, seconds: Double) throws -> URL? {
        let input = try AVAudioFile(forReading: file)
        let format = input.processingFormat
        let length = AVAudioFramePosition(seconds * format.sampleRate)
        guard length < input.length,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length))
        else { return nil }

        input.framePosition = (input.length - length) / 2
        try input.read(into: buffer, frameCount: buffer.frameCapacity)

        let excerpt = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).caf")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: format.sampleRate,
            AVNumberOfChannelsKey: format.channelCount,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false
        ]
        do {
            try AVAudioFile(forWriting: excerpt, settings: settings).write(from: buffer)
        } catch {
            try? FileManager.default.removeItem(at: excerpt)
            throw error
        }
        return excerpt
    }
}
