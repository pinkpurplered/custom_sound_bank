import AVFoundation
import Foundation

/// Builds a playable chromatic sample set by resampling one recording.
enum PitchShiftGenerator {
    static let lowestMIDINote: UInt8 = 0
    static let highestMIDINote: UInt8 = 127
    static let defaultRootNote: UInt8 = 60

    static func generate(
        from sourceURL: URL,
        rootNote: UInt8,
        into directory: URL
    ) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let sourceFile = try AVAudioFile(forReading: sourceURL)
        let format = sourceFile.processingFormat
        let frameCount = AVAudioFrameCount(sourceFile.length)
        guard frameCount > 0,
              let sourceBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            throw NSError(domain: "PitchShiftGenerator", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "The recording is empty."
            ])
        }
        try sourceFile.read(into: sourceBuffer)

        let originalURL = directory.appendingPathComponent("original.caf")
        if FileManager.default.fileExists(atPath: originalURL.path) {
            try FileManager.default.removeItem(at: originalURL)
        }
        try write(buffer: sourceBuffer, to: originalURL)

        for note in lowestMIDINote...highestMIDINote {
            let destination = sampleURL(note: note, in: directory)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            if note == rootNote {
                try write(buffer: sourceBuffer, to: destination)
            } else {
                let shifted = try resample(sourceBuffer, from: rootNote, to: note)
                try write(buffer: shifted, to: destination)
            }
        }
    }

    static func sampleURL(note: UInt8, in directory: URL) -> URL {
        directory.appendingPathComponent(String(format: "note-%03d.caf", note))
    }

    static func resample(_ source: AVAudioPCMBuffer, from rootNote: UInt8, to targetNote: UInt8) throws -> AVAudioPCMBuffer {
        let ratio = pow(2.0, Double(Int(targetNote) - Int(rootNote)) / 12.0)
        let inputFrames = Int(source.frameLength)
        let outputFrames = max(1, Int((Double(inputFrames) / ratio).rounded()))
        guard let output = AVAudioPCMBuffer(pcmFormat: source.format, frameCapacity: AVAudioFrameCount(outputFrames)) else {
            throw NSError(domain: "PitchShiftGenerator", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Could not allocate a pitch-shifted buffer."
            ])
        }
        output.frameLength = AVAudioFrameCount(outputFrames)

        let channels = Int(source.format.channelCount)
        guard let sourceChannels = source.floatChannelData, let outputChannels = output.floatChannelData else {
            throw NSError(domain: "PitchShiftGenerator", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "The recording format is not supported."
            ])
        }

        for channel in 0..<channels {
            let input = sourceChannels[channel]
            let dest = outputChannels[channel]
            for frame in 0..<outputFrames {
                let sourceIndex = Double(frame) * ratio
                let left = Int(sourceIndex)
                let right = min(left + 1, inputFrames - 1)
                let fraction = Float(sourceIndex - Double(left))
                if left >= inputFrames {
                    dest[frame] = 0
                } else {
                    dest[frame] = input[left] + (input[right] - input[left]) * fraction
                }
            }
        }
        return output
    }

    private static func write(buffer: AVAudioPCMBuffer, to url: URL) throws {
        let file = try AVAudioFile(forWriting: url, settings: buffer.format.settings)
        try file.write(from: buffer)
    }
}
