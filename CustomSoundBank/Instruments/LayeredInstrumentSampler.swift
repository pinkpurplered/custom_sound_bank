import AudioToolbox
import AVFoundation
import Foundation
import QuartzCore

/// Plays multiple bundled pads simultaneously through a sub-mixer.
final class LayeredInstrumentSampler {
    private let layerMixer = AVAudioMixerNode()
    private var samplers: [AVAudioUnitSampler] = []
    private var layerEQs: [AVAudioUnitEQ?] = []
    private var layerPadIDs: [String] = []
    private var layerVolumes: [Float] = []
    private var vibratoProfiles: [LayerVibratoProfile] = []
    private var toneProfiles: [LayerToneProfile] = []
    private var layerVelocityScales: [Float] = []
    private var vibratoEngines: [WoodwindVibratoEngine?] = []
    private var layerBankURLs: [URL] = []
    private var layerPrograms: [UInt8] = []
    private(set) var loadedPadID: String?
    private var masterVolume: Float = 1
    private var userModulation: Float = 0
    private var userPitchBend: Float = 0

    var node: AVAudioNode { layerMixer }

    func setVolume(_ volume: Float) {
        masterVolume = max(0, min(1, volume))
        applyLayerVolumes()
    }

    func setLayerVolume(padID: String, volume: Float) {
        guard let index = layerPadIDs.firstIndex(of: padID) else { return }
        layerVolumes[index] = max(0, min(1, volume))
        applyLayerVolumes()
    }

    func load(
        padID: String,
        layers: [(pad: BundledPad, volume: Float, vibratoProfile: LayerVibratoProfile, toneProfile: LayerToneProfile)],
        into audioEngine: AudioEngineController
    ) throws {
        allNotesOff()

        struct PreparedLayer {
            let pad: BundledPad
            let volume: Float
            let vibratoProfile: LayerVibratoProfile
            let toneProfile: LayerToneProfile
            let bankURL: URL
        }

        let prepared: [PreparedLayer] = try layers.map { layer in
            let bankURL = try SoundFontFile.url(named: layer.pad.soundFontFileName ?? "GeneralUser-GS")
            return PreparedLayer(
                pad: layer.pad,
                volume: layer.volume,
                vibratoProfile: layer.vibratoProfile,
                toneProfile: layer.toneProfile,
                bankURL: bankURL
            )
        }

        try audioEngine.attachAndConnect(layerMixer, to: audioEngine.mainMixer)

        var newSamplers: [AVAudioUnitSampler] = []
        var newEQs: [AVAudioUnitEQ?] = []
        var newPadIDs: [String] = []
        var newVolumes: [Float] = []
        var newVibrato: [LayerVibratoProfile] = []
        var newTone: [LayerToneProfile] = []
        var newScales: [Float] = []
        var newVibratoEngines: [WoodwindVibratoEngine?] = []
        var newBankURLs: [URL] = []
        var newPrograms: [UInt8] = []
        var pendingSampler: AVAudioUnitSampler?
        var pendingEQ: AVAudioUnitEQ?

        do {
            for layer in prepared {
                let sampler = AVAudioUnitSampler()
                pendingSampler = sampler
                let toneSettings = Self.toneSettings(for: layer.toneProfile)
                let eq = toneSettings.flatMap { Self.makeHighCutEQ(frequency: $0.highCutHz) }
                pendingEQ = eq
                if let eq {
                    try audioEngine.attachAndConnect(eq, to: layerMixer)
                    try audioEngine.attachAndConnect(sampler, to: eq)
                } else {
                    try audioEngine.attachAndConnect(sampler, to: layerMixer)
                }
                try audioEngine.loadSoundBankInstrument(
                    on: sampler,
                    at: layer.bankURL,
                    program: layer.pad.gmProgram,
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: UInt8(kAUSampler_DefaultBankLSB)
                )
                applyToneSettings(toneSettings, to: sampler)
                pendingSampler = nil
                pendingEQ = nil

                newSamplers.append(sampler)
                newEQs.append(eq)
                newPadIDs.append(layer.pad.id)
                newVolumes.append(layer.volume)
                newVibrato.append(layer.vibratoProfile)
                newTone.append(layer.toneProfile)
                newBankURLs.append(layer.bankURL)
                newPrograms.append(layer.pad.gmProgram)
                newScales.append(toneSettings?.velocityScale ?? 1)
                if layer.vibratoProfile == .woodwind {
                    newVibratoEngines.append(WoodwindVibratoEngine(sampler: sampler))
                } else {
                    newVibratoEngines.append(nil)
                }
            }
        } catch {
            if let pendingSampler { audioEngine.detach(node: pendingSampler) }
            if let pendingEQ { audioEngine.detach(node: pendingEQ) }
            for sampler in newSamplers { audioEngine.detach(node: sampler) }
            for eq in newEQs.compactMap({ $0 }) { audioEngine.detach(node: eq) }
            throw error
        }

        let previousSamplers = samplers
        let previousEQs = layerEQs
        for vibrato in vibratoEngines {
            vibrato?.stop()
        }
        samplers = newSamplers
        layerEQs = newEQs
        layerPadIDs = newPadIDs
        layerVolumes = newVolumes
        vibratoProfiles = newVibrato
        toneProfiles = newTone
        layerVelocityScales = newScales
        vibratoEngines = newVibratoEngines
        layerBankURLs = newBankURLs
        layerPrograms = newPrograms
        applyLayerVolumes()
        applyPerformanceControls()
        loadedPadID = padID

        for sampler in previousSamplers {
            audioEngine.detach(node: sampler)
        }
        for eq in previousEQs.compactMap({ $0 }) {
            audioEngine.detach(node: eq)
        }
    }

    /// Call after the last graph stop/start so each layer keeps its own program.
    func applyLoadedPrograms(into audioEngine: AudioEngineController) throws {
        guard !samplers.isEmpty else { return }
        try audioEngine.applySoundBankInstruments {
            for (index, sampler) in samplers.enumerated() {
                try audioEngine.reloadSoundBankInstrument(
                    on: sampler,
                    at: layerBankURLs[index],
                    program: layerPrograms[index],
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: UInt8(kAUSampler_DefaultBankLSB)
                )
                applyToneSettings(Self.toneSettings(for: toneProfiles[index]), to: sampler)
            }
        }
        applyLayerVolumes()
        applyPerformanceControls()
    }

    func tearDown(from audioEngine: AudioEngineController) {
        try? audioEngine.mutateGraph {
            tearDownGraph(in: audioEngine)
            loadedPadID = nil
        }
    }

    func noteOn(note: UInt8, velocity: UInt8) {
        for (index, sampler) in samplers.enumerated() {
            let scaledVelocity = Self.scaledVelocity(velocity, scale: layerVelocityScales[index])
            sampler.startNote(note, withVelocity: scaledVelocity, onChannel: 0)
            vibratoEngines[index]?.noteOn()
        }
    }

    func noteOff(note: UInt8) {
        for (index, sampler) in samplers.enumerated() {
            sampler.stopNote(note, onChannel: 0)
            vibratoEngines[index]?.noteOff()
        }
    }

    func setModulation(_ value: Float) {
        userModulation = max(0, min(1, value))
        applyPerformanceControls()
    }

    func setPitchBend(_ normalized: Float) {
        userPitchBend = max(-1, min(1, normalized))
        applyPerformanceControls()
    }

    func allNotesOff() {
        for sampler in samplers {
            for note: UInt8 in 0...127 {
                sampler.stopNote(note, onChannel: 0)
            }
        }
        for engine in vibratoEngines {
            engine?.allNotesOff()
        }
    }

    private func tearDownGraph(in audioEngine: AudioEngineController) {
        let engine = audioEngine.engine
        for engine in vibratoEngines {
            engine?.stop()
        }
        for sampler in samplers {
            if engine.attachedNodes.contains(sampler) {
                engine.disconnectNodeOutput(sampler)
                engine.detach(sampler)
            }
        }
        for eq in layerEQs {
            guard let eq else { continue }
            if engine.attachedNodes.contains(eq) {
                engine.disconnectNodeOutput(eq)
                engine.detach(eq)
            }
        }
        samplers = []
        layerEQs = []
        layerPadIDs = []
        layerVolumes = []
        vibratoProfiles = []
        toneProfiles = []
        layerVelocityScales = []
        vibratoEngines = []
        layerBankURLs = []
        layerPrograms = []
        if engine.attachedNodes.contains(layerMixer) {
            engine.disconnectNodeOutput(layerMixer)
            engine.detach(layerMixer)
        }
    }

    private func applyLayerVolumes() {
        for (index, sampler) in samplers.enumerated() {
            let layerVolume = layerVolumes[index]
            sampler.volume = layerVolume * masterVolume
        }
    }

    private func applyPerformanceControls() {
        let midiModulation = UInt8(max(0, min(127, Int(userModulation * 127))))
        let midiPitchBend = MIDIUtilities.pitchBendMIDIValue(from: userPitchBend)

        for (index, sampler) in samplers.enumerated() {
            if vibratoProfiles[index] == .woodwind {
                vibratoEngines[index]?.updateUserControls(
                    pitchBend: userPitchBend,
                    modulation: userModulation
                )
            } else if toneProfiles[index] == .softShimmer {
                // Keep mallet shimmer steady — mod wheel re-triggers metallic tremolo.
                sampler.sendController(1, withValue: 0, onChannel: 0)
                sampler.sendController(92, withValue: 0, onChannel: 0)
                sampler.sendPitchBend(midiPitchBend, onChannel: 0)
            } else {
                sampler.sendController(1, withValue: midiModulation, onChannel: 0)
                sampler.sendPitchBend(midiPitchBend, onChannel: 0)
            }
        }
    }

    private struct ToneSettings {
        let velocityScale: Float
        let highCutHz: Float
        let brightness: UInt8
    }

    private static func toneSettings(for profile: LayerToneProfile) -> ToneSettings? {
        switch profile {
        case .none:
            return nil
        case .softShimmer:
            return ToneSettings(velocityScale: 0.74, highCutHz: 5_400, brightness: 72)
        }
    }

    private static func makeHighCutEQ(frequency: Float) -> AVAudioUnitEQ {
        let eq = AVAudioUnitEQ(numberOfBands: 1)
        let band = eq.bands[0]
        band.filterType = .lowPass
        band.frequency = frequency
        band.bandwidth = 0.8
        band.gain = 0
        band.bypass = false
        eq.globalGain = 0
        return eq
    }

    private func applyToneSettings(_ settings: ToneSettings?, to sampler: AVAudioUnitSampler) {
        guard let settings else { return }
        sampler.sendController(74, withValue: settings.brightness, onChannel: 0)
        sampler.sendController(92, withValue: 0, onChannel: 0)
        sampler.sendController(1, withValue: 0, onChannel: 0)
    }

    private static func scaledVelocity(_ velocity: UInt8, scale: Float) -> UInt8 {
        UInt8(max(1, min(127, Int(round(Float(velocity) * scale)))))
    }
}

// MARK: - Woodwind vibrato

/// Pitch-only jaw vibrato for saxophone layers — no CC1 (soundfont mod wheel sounds synthetic).
private final class WoodwindVibratoEngine {
    private weak var sampler: AVAudioUnitSampler?
    private var activeNoteCount = 0
    private var phase: Float = 0
    private var vibratoDepth: Float = 0
    private var timer: DispatchSourceTimer?
    private let timerQueue = DispatchQueue(label: "woodwind.vibrato", qos: .userInteractive)
    private var lastTickTime: CFTimeInterval = 0
    private var noteOnTime: CFTimeInterval = 0

    private let rateHz: Float = 4.3
    private let maxPitchDepthCents: Float = 16
    private let autoVibratoDelay: Float = 0.9
    private let autoVibratoFadeIn: Float = 0.7
    private let autoVibratoDepth: Float = 0.22

    private var userPitchBend: Float = 0
    private var userModulation: Float = 0

    init(sampler: AVAudioUnitSampler) {
        self.sampler = sampler
        sampler.sendController(1, withValue: 0, onChannel: 0)
    }

    func noteOn() {
        activeNoteCount += 1
        if activeNoteCount == 1 {
            noteOnTime = CACurrentMediaTime()
            lastTickTime = noteOnTime
            vibratoDepth = 0
            phase = Float.random(in: 0...(2 * .pi))
            startTimer()
        }
    }

    func noteOff() {
        activeNoteCount = max(0, activeNoteCount - 1)
        if activeNoteCount == 0 {
            stopTimer()
            vibratoDepth = 0
            applyPitch(userPitchBend)
        }
    }

    func allNotesOff() {
        activeNoteCount = 0
        stopTimer()
        vibratoDepth = 0
        applyPitch(userPitchBend)
    }

    func updateUserControls(pitchBend: Float, modulation: Float) {
        userPitchBend = pitchBend
        userModulation = modulation
        if activeNoteCount > 0 {
            tick()
        } else {
            applyPitch(userPitchBend)
        }
    }

    func stop() {
        allNotesOff()
    }

    private func startTimer() {
        guard timer == nil else { return }
        let source = DispatchSource.makeTimerSource(queue: timerQueue)
        source.schedule(deadline: .now(), repeating: .milliseconds(12), leeway: .milliseconds(3))
        source.setEventHandler { [weak self] in self?.tick() }
        source.resume()
        timer = source
    }

    private func stopTimer() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        guard activeNoteCount > 0, let sampler else { return }

        let now = CACurrentMediaTime()
        let delta = Float(now - lastTickTime)
        lastTickTime = now

        let held = Float(now - noteOnTime)
        let autoEnvelope: Float
        if held < autoVibratoDelay {
            autoEnvelope = 0
        } else {
            autoEnvelope = min(1, (held - autoVibratoDelay) / autoVibratoFadeIn)
        }

        let modDriven = userModulation * userModulation
        let targetDepth = min(1, autoEnvelope * autoVibratoDepth + modDriven * 0.85)
        vibratoDepth += (targetDepth - vibratoDepth) * min(1, delta * 6)

        phase += 2 * .pi * rateHz * delta
        let pitchCents = sin(phase) * maxPitchDepthCents * vibratoDepth
        let pitchOffset = userPitchBend + pitchCents / 200.0

        applyPitch(pitchOffset, sampler: sampler)
    }

    private func applyPitch(_ offset: Float, sampler: AVAudioUnitSampler? = nil) {
        guard let sampler = sampler ?? self.sampler else { return }
        sampler.sendPitchBend(MIDIUtilities.pitchBendMIDIValue(from: offset), onChannel: 0)
    }
}
