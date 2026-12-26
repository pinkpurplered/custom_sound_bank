import AVFoundation
import Foundation

/// Plays pre-generated pitch-shifted samples from one recorded note.
final class SampledRecordingPlayer {
    private let mixer = AVAudioMixerNode()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [UInt8: AVAudioPCMBuffer] = [:]
    private var activePlayers: [UInt8: AVAudioPlayerNode] = [:]
    private var nextPlayerIndex = 0
    private(set) var loadedPadID: String?
    private var masterVolume: Float = 1

    private static let voiceCount = 16

    var node: AVAudioNode { mixer }

    func setVolume(_ volume: Float) {
        masterVolume = max(0, min(1, volume))
        mixer.outputVolume = masterVolume
    }

    func load(padID: String, directory: URL, into audioEngine: AudioEngineController) throws {
        allNotesOff()
        var loaded: [UInt8: AVAudioPCMBuffer] = [:]
        for note: UInt8 in PitchShiftGenerator.lowestMIDINote...PitchShiftGenerator.highestMIDINote {
            let url = PitchShiftGenerator.sampleURL(note: note, in: directory)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            let file = try AVAudioFile(forReading: url)
            let frames = AVAudioFrameCount(file.length)
            guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else {
                continue
            }
            try file.read(into: buffer)
            if let existing = loaded.values.first,
               existing.format.channelCount != buffer.format.channelCount
                || existing.format.sampleRate != buffer.format.sampleRate {
                continue
            }
            loaded[note] = buffer
        }
        guard !loaded.isEmpty else {
            throw NSError(domain: "SampledRecordingPlayer", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "This recorded sound has no playable pitches."
            ])
        }

        guard let playbackFormat = loaded.values.first?.format else {
            throw NSError(domain: "SampledRecordingPlayer", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "This recorded sound has no playable pitches."
            ])
        }

        try audioEngine.attachAndConnect(mixer, to: audioEngine.mainMixer)
        try connectPlayers(using: playbackFormat, to: mixer, into: audioEngine)

        buffers = loaded
        loadedPadID = padID
        mixer.outputVolume = masterVolume
    }

    /// Recorded CAFs are mono. Connecting player nodes with `format: nil` leaves
    /// them stereo, and `scheduleBuffer` then raises an uncaught exception.
    private func connectPlayers(
        using format: AVAudioFormat,
        to mixer: AVAudioMixerNode,
        into audioEngine: AudioEngineController
    ) throws {
        if players.isEmpty {
            for _ in 0..<Self.voiceCount {
                let player = AVAudioPlayerNode()
                try audioEngine.attachAndConnect(player, to: mixer, format: format)
                players.append(player)
            }
        } else {
            for player in players {
                try audioEngine.attachAndConnect(player, to: mixer, format: format)
            }
        }
    }

    func tearDown(from audioEngine: AudioEngineController) {
        allNotesOff()
        for player in players {
            audioEngine.detach(node: player)
        }
        players = []
        audioEngine.detach(node: mixer)
        buffers = [:]
        loadedPadID = nil
    }

    func noteOn(note: UInt8, velocity: UInt8) {
        guard let buffer = buffers[note], !players.isEmpty else { return }
        noteOff(note: note)
        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count
        player.stop()
        player.volume = MIDIUtilities.clampVelocity(velocity)
        let outputFormat = player.outputFormat(forBus: 0)
        guard outputFormat.channelCount == buffer.format.channelCount,
              outputFormat.sampleRate == buffer.format.sampleRate else {
            return
        }
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
        activePlayers[note] = player
    }

    func noteOff(note: UInt8) {
        guard let player = activePlayers.removeValue(forKey: note) else { return }
        player.stop()
    }

    func allNotesOff() {
        for player in players {
            player.stop()
        }
        activePlayers.removeAll()
    }
}
