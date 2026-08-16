import Foundation

enum SelectedInstrument: Equatable, Sendable {
    case bundled(BundledPad)

    var displayName: String {
        switch self {
        case .bundled(let pad):
            return pad.displayName
        }
    }
}

struct MIDINoteEvent: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case noteOn(note: UInt8, velocity: UInt8)
        case noteOff(note: UInt8, velocity: UInt8)
        case sustain(isDown: Bool)
        case modulation(value: UInt8)
        case pitchBend(value: UInt16)
        case allNotesOff
    }

    let channel: UInt8
    let kind: Kind
}

struct AudioRouteSnapshot: Equatable, Sendable {
    var outputName: String
    var inputName: String
    var sampleRate: Double
    var isExternalOutput: Bool
}

struct MIDISourceSnapshot: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let isConnected: Bool
}
