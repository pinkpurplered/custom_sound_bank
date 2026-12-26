import AVFoundation
import Foundation

/// Thread-safe MIDI-to-audio path. Called directly from the Core MIDI read callback.
final class InstrumentPerformanceCore: @unchecked Sendable {
    private let lock = NSLock()
    private let bundledSampler = BundledInstrumentSampler()
    private let layeredSampler = LayeredInstrumentSampler()
    private let sampledPlayer = SampledRecordingPlayer()
    private var usingLayeredSampler = false
    private var usingSampledPlayer = false
    private weak var audioEngine: AudioEngineController?
    private var selectedInstrument: SelectedInstrument = .bundled(BundledPad.defaultPad)
    private var sustainDown = false
    private var sustainedNotes = Set<UInt8>()
    private var instrumentVolume: Float = 1
    private var modulation: Float = 0
    private var pitchBend: Float = 0
    private var transposeSemitones: Int = 0
    private var midiChannelFilter: UInt8 = 0

    func configure(audioEngine: AudioEngineController) {
        lock.lock()
        defer { lock.unlock() }
        self.audioEngine = audioEngine
    }

    func setMIDIChannelFilter(_ channel: UInt8) {
        lock.lock()
        defer { lock.unlock() }
        midiChannelFilter = channel
    }

    func selectBundled(_ pad: BundledPad, layerVolumeOverrides: [String: Float] = [:]) throws {
        lock.lock()
        defer { lock.unlock() }
        guard let audioEngine else {
            throw NSError(domain: "InstrumentPerformanceCore", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Audio engine is not configured."
            ])
        }
        allNotesOffLocked()
        if let folderName = pad.recordedSampleFolderName {
            layeredSampler.tearDown(from: audioEngine)
            try sampledPlayer.load(
                padID: pad.id,
                directory: UserSoundLibrary.recordedFolder(named: folderName),
                into: audioEngine
            )
            try audioEngine.connectInstrument(sampledPlayer.node)
            usingLayeredSampler = false
            usingSampledPlayer = true
        } else if let layerSpecs = pad.layers {
            let resolvedLayers = layerSpecs.compactMap { spec -> (pad: BundledPad, volume: Float, vibratoProfile: LayerVibratoProfile, toneProfile: LayerToneProfile)? in
                guard let layerPad = BundledPad.pad(withID: spec.padID) else { return nil }
                let volume = layerVolumeOverrides[spec.padID] ?? spec.volume
                return (layerPad, volume, spec.vibratoProfile, spec.toneProfile)
            }
            guard !resolvedLayers.isEmpty else {
                throw NSError(domain: "InstrumentPerformanceCore", code: 2, userInfo: [
                    NSLocalizedDescriptionKey: "Layered pad \(pad.id) has no valid layers."
                ])
            }
            try layeredSampler.load(padID: pad.id, layers: resolvedLayers, into: audioEngine)
            try audioEngine.connectInstrument(layeredSampler.node)
            usingLayeredSampler = true
            usingSampledPlayer = false
            sampledPlayer.tearDown(from: audioEngine)
            try layeredSampler.applyLoadedPrograms(into: audioEngine)
        } else {
            layeredSampler.tearDown(from: audioEngine)
            sampledPlayer.tearDown(from: audioEngine)
            try bundledSampler.load(pad: pad, into: audioEngine)
            try audioEngine.connectInstrument(bundledSampler.node)
            usingLayeredSampler = false
            usingSampledPlayer = false
            try bundledSampler.applyLoadedProgram(into: audioEngine)
        }
        selectedInstrument = .bundled(pad)
        applyInstrumentVolumeLocked()
        applyPerformanceControlsLocked()
    }

    func setInstrumentVolume(_ volume: Float) {
        lock.lock()
        defer { lock.unlock() }
        instrumentVolume = max(0, min(1, volume))
        applyInstrumentVolumeLocked()
    }

    func setLayerVolume(layerPadID: String, volume: Float) {
        lock.lock()
        defer { lock.unlock() }
        layeredSampler.setLayerVolume(padID: layerPadID, volume: volume)
    }

    func setModulation(_ value: Float) {
        lock.lock()
        defer { lock.unlock() }
        modulation = max(0, min(1, value))
        applyModulationLocked()
    }

    func setPitchBend(_ value: Float) {
        lock.lock()
        defer { lock.unlock() }
        pitchBend = max(-1, min(1, value))
        applyPitchBendLocked()
    }

    func setTransposeSemitones(_ semitones: Int) {
        lock.lock()
        defer { lock.unlock() }
        transposeSemitones = max(-12, min(12, semitones))
    }

    func handleMIDI(_ event: MIDINoteEvent) {
        lock.lock()
        defer { lock.unlock() }
        let channelFilter = midiChannelFilter
        guard channelFilter == 0 || event.channel == channelFilter else { return }
        switch event.kind {
        case .noteOn(let note, let velocity):
            if velocity == 0 {
                noteOffLocked(note: note)
            } else {
                noteOnLocked(note: note, velocity: velocity)
            }
        case .noteOff(let note, _):
            noteOffLocked(note: note)
        case .sustain(let isDown):
            setSustainLocked(isDown)
        case .modulation(let value):
            modulation = MIDIUtilities.normalizedModulation(value)
            applyModulationLocked()
        case .pitchBend(let value):
            pitchBend = MIDIUtilities.normalizedPitchBend(value)
            applyPitchBendLocked()
        case .allNotesOff:
            allNotesOffLocked()
        }
    }

    func noteOn(note: UInt8, velocity: UInt8) {
        lock.lock()
        defer { lock.unlock() }
        noteOnLocked(note: note, velocity: velocity)
    }

    func noteOff(note: UInt8) {
        lock.lock()
        defer { lock.unlock() }
        noteOffLocked(note: note)
    }

    func allNotesOff() {
        lock.lock()
        defer { lock.unlock() }
        allNotesOffLocked()
    }

    var currentInstrument: SelectedInstrument {
        lock.lock()
        defer { lock.unlock() }
        return selectedInstrument
    }

    private func noteOnLocked(note: UInt8, velocity: UInt8) {
        sustainedNotes.remove(note)
        let transposedNote = transposed(note)
        if usingSampledPlayer {
            sampledPlayer.noteOn(note: transposedNote, velocity: velocity)
        } else if usingLayeredSampler {
            layeredSampler.noteOn(note: transposedNote, velocity: velocity)
        } else {
            bundledSampler.noteOn(note: transposedNote, velocity: velocity)
        }
    }

    private func noteOffLocked(note: UInt8) {
        if sustainDown {
            sustainedNotes.insert(note)
            return
        }
        let transposedNote = transposed(note)
        if usingSampledPlayer {
            sampledPlayer.noteOff(note: transposedNote)
        } else if usingLayeredSampler {
            layeredSampler.noteOff(note: transposedNote)
        } else {
            bundledSampler.noteOff(note: transposedNote)
        }
    }

    private func transposed(_ note: UInt8) -> UInt8 {
        MIDIUtilities.transposedNote(note, by: transposeSemitones)
    }

    private func setSustainLocked(_ isDown: Bool) {
        sustainDown = isDown
        if !isDown {
            let notes = sustainedNotes
            sustainedNotes.removeAll()
            notes.forEach { noteOffLocked(note: $0) }
        }
    }

    private func allNotesOffLocked() {
        sustainedNotes.removeAll()
        sustainDown = false
        bundledSampler.allNotesOff()
        layeredSampler.allNotesOff()
        sampledPlayer.allNotesOff()
    }

    private func applyInstrumentVolumeLocked() {
        if usingSampledPlayer {
            sampledPlayer.setVolume(instrumentVolume)
        } else if usingLayeredSampler {
            layeredSampler.setVolume(instrumentVolume)
        } else {
            bundledSampler.setVolume(instrumentVolume)
        }
    }

    private func applyPerformanceControlsLocked() {
        applyModulationLocked()
        applyPitchBendLocked()
    }

    private func applyModulationLocked() {
        if usingSampledPlayer {
            return
        } else if usingLayeredSampler {
            layeredSampler.setModulation(modulation)
        } else {
            bundledSampler.setModulation(modulation)
        }
    }

    private func applyPitchBendLocked() {
        if usingSampledPlayer {
            return
        } else if usingLayeredSampler {
            layeredSampler.setPitchBend(pitchBend)
        } else {
            bundledSampler.setPitchBend(pitchBend)
        }
    }
}
