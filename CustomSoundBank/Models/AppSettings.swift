import Foundation

struct AppSettings: Equatable, Sendable {
    var masterVolume: Float
    var midiChannel: UInt8
    var transposeSemitones: Int
    var favoriteBundledPadIDs: [String]
    var bundledPadVolumes: [String: Float]
    /// Per-layer volume overrides for layered pads: layeredPadID → layerPadID → volume.
    var layeredPadLayerVolumes: [String: [String: Float]]

    static let `default` = AppSettings(
        masterVolume: 0.85,
        midiChannel: 0,
        transposeSemitones: 0,
        favoriteBundledPadIDs: BundledPad.defaultFavoritePadIDs,
        bundledPadVolumes: [:],
        layeredPadLayerVolumes: [:]
    )
}
