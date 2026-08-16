import Foundation

struct LiveSet: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var favoriteBundledPadIDs: [String]
    var bundledPadVolumes: [String: Float]
    var layeredPadLayerVolumes: [String: [String: Float]]
    var selectedBundledPadID: String?

    init(
        id: UUID = UUID(),
        name: String,
        favoriteBundledPadIDs: [String] = [],
        bundledPadVolumes: [String: Float] = [:],
        layeredPadLayerVolumes: [String: [String: Float]] = [:],
        selectedBundledPadID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.favoriteBundledPadIDs = favoriteBundledPadIDs
        self.bundledPadVolumes = bundledPadVolumes
        self.layeredPadLayerVolumes = layeredPadLayerVolumes
        self.selectedBundledPadID = selectedBundledPadID
    }

    static func from(
        name: String,
        settings: AppSettings,
        selectedBundledPadID: String?
    ) -> LiveSet {
        LiveSet(
            name: name,
            favoriteBundledPadIDs: settings.favoriteBundledPadIDs,
            bundledPadVolumes: settings.bundledPadVolumes,
            layeredPadLayerVolumes: settings.layeredPadLayerVolumes,
            selectedBundledPadID: selectedBundledPadID
        )
    }

    func apply(to settings: inout AppSettings) {
        settings.favoriteBundledPadIDs = favoriteBundledPadIDs
        settings.bundledPadVolumes = bundledPadVolumes
        settings.layeredPadLayerVolumes = layeredPadLayerVolumes
    }
}
