import AudioToolbox
import AVFoundation
import Foundation

final class BundledInstrumentSampler {
    private var sampler = AVAudioUnitSampler()
    private(set) var loadedPadID: String?
    private var loadedBankURL: URL?
    private var loadedProgram: UInt8 = 0
    private var loadedBankMSB: UInt8 = 0
    private var loadedBankLSB: UInt8 = 0

    var node: AVAudioNode { sampler }

    func setVolume(_ volume: Float) {
        sampler.volume = max(0, min(1, volume))
    }

    func load(pad: BundledPad, into audioEngine: AudioEngineController) throws {
        allNotesOff()
        let bankURL: URL
        let bankMSB: UInt8
        let bankLSB: UInt8
        if let importedName = pad.importedSoundFontFileName {
            bankURL = try SoundFontFile.importedURL(named: importedName)
            let banks = SoundFontFile.samplerBankBytes(for: pad.soundFontBank)
            bankMSB = banks.msb
            bankLSB = banks.lsb
        } else {
            bankURL = try SoundFontFile.url(named: pad.soundFontFileName ?? "GeneralUser-GS")
            bankMSB = UInt8(kAUSampler_DefaultMelodicBankMSB)
            bankLSB = UInt8(kAUSampler_DefaultBankLSB)
        }

        let newSampler = AVAudioUnitSampler()
        newSampler.volume = sampler.volume
        // Load only after the unit is in a running graph. Doing this inside
        // mutateGraph (engine stopped, sampler detached) traps in DlsCollection.
        try audioEngine.attachAndConnect(newSampler, to: audioEngine.mainMixer)
        do {
            try audioEngine.loadSoundBankInstrument(
                on: newSampler,
                at: bankURL,
                program: pad.gmProgram,
                bankMSB: bankMSB,
                bankLSB: bankLSB
            )
        } catch {
            audioEngine.detach(node: newSampler)
            throw error
        }

        try audioEngine.mutateGraph {
            let previous = sampler
            if previous !== newSampler, audioEngine.engine.attachedNodes.contains(previous) {
                audioEngine.detach(node: previous)
            }
            sampler = newSampler
        }
        loadedPadID = pad.id
        loadedBankURL = bankURL
        loadedProgram = pad.gmProgram
        loadedBankMSB = bankMSB
        loadedBankLSB = bankLSB
    }

    /// Call after the last graph stop/start so the selected program is the one that plays.
    func applyLoadedProgram(into audioEngine: AudioEngineController) throws {
        guard let loadedBankURL else { return }
        try audioEngine.applySoundBankInstruments {
            try audioEngine.reloadSoundBankInstrument(
                on: sampler,
                at: loadedBankURL,
                program: loadedProgram,
                bankMSB: loadedBankMSB,
                bankLSB: loadedBankLSB
            )
        }
    }

    func noteOn(note: UInt8, velocity: UInt8) {
        sampler.startNote(note, withVelocity: velocity, onChannel: 0)
    }

    func noteOff(note: UInt8) {
        sampler.stopNote(note, onChannel: 0)
    }

    func setModulation(_ value: Float) {
        let midiValue = UInt8(max(0, min(127, Int(value * 127))))
        sampler.sendController(1, withValue: midiValue, onChannel: 0)
    }

    func setPitchBend(_ normalized: Float) {
        sampler.sendPitchBend(MIDIUtilities.pitchBendMIDIValue(from: normalized), onChannel: 0)
    }

    func allNotesOff() {
        for note: UInt8 in 0...127 {
            sampler.stopNote(note, onChannel: 0)
        }
    }
}
