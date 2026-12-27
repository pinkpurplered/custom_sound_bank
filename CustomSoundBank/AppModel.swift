import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published var settings = AppSettings.default {
        didSet {
            if !isApplyingLiveSet {
                liveSetIsDirty = true
            }
            persistTranspose()
        }
    }
    @Published private(set) var liveSets: [LiveSet] = []
    @Published private(set) var activeLiveSetID: UUID?
    @Published private(set) var liveSetIsDirty = false
    @Published private(set) var startupError: String?
    @Published private(set) var customLayerStacks: [CustomLayerStack] = []
    @Published private(set) var importedSoundFonts: [ImportedSoundFont] = []
    @Published private(set) var recordedSampleSounds: [RecordedSampleSound] = []
    @Published var userSoundError: String?

    private var cancellables = Set<AnyCancellable>()
    private var isApplyingLiveSet = false
    private var suppressLiveSetDirty = false

    private static let favoritesKey = "favoriteBundledPadIDs"
    private static let bundledVolumesKey = "bundledPadVolumes"
    private static let layeredLayerVolumesKey = "layeredPadLayerVolumes"
    private static let transposeKey = "transposeSemitones"
    private static let liveSetsKey = "liveSets"
    private static let activeLiveSetKey = "activeLiveSetID"

    /// Maps pre-catalog InstrumentKind ids saved in UserDefaults to current BundledPad ids.
    private static let legacyFavoritePadIDs: [String: String] = [
        "piano": "piano_grand",
        "strings": "strings_ensemble",
        "organ": "organ_church",
        "musicBox": "musicbox_vibraphone",
        "synthLead": "synth_lead_saw",
        "synthPad": "synth_pad_warm",
    ]

    let audioEngine = AudioEngineController()
    let midiService = MIDIService()
    let instrumentRouter = InstrumentRouter()
    private weak var storeKit: StoreKitManager?

    var proExpansionUnlocked: Bool {
        true
    }

    func bindStoreKit(_ manager: StoreKitManager) {
        storeKit = manager
    }

    var activeLiveSet: LiveSet? {
        guard let activeLiveSetID else { return nil }
        return liveSets.first { $0.id == activeLiveSetID }
    }

    init() {
        if ProcessInfo.processInfo.environment["UITEST_RESET_STATE"] == "1",
           let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
            UserSoundLibrary.resetStorage()
        }

        loadUserSounds()
        loadLiveSets()
        instrumentRouter.setTransposeSemitones(settings.transposeSemitones)

        instrumentRouter.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        midiService.setEventHandlers(
            performance: { [weak self] event in
                self?.instrumentRouter.performanceCore.handleMIDI(event)
            },
            ui: { [weak self] event in
                guard let self else { return }
                Task { @MainActor in
                    self.instrumentRouter.handleMIDIUI(event, channelFilter: self.settings.midiChannel)
                    self.midiService.recordReceivedEvent(event)
                }
            }
        )

        audioEngine.installObservers(
            onInterruption: { [weak self] in
                Task { @MainActor in
                    self?.recoverAudio()
                }
            },
            onRouteChange: { [weak self] in
                Task { @MainActor in
                    self?.audioEngine.refreshRouteSnapshot()
                }
            }
        )

        Task {
            await bootstrap()
        }
    }

    func bootstrap() async {
        instrumentRouter.configure(audioEngine: audioEngine)
        instrumentRouter.setMIDIChannelFilter(settings.midiChannel)
        do {
            try audioEngine.start()
            audioEngine.setMasterVolume(settings.masterVolume)
            applyActiveLiveSetSelection()
            midiService.connectFirstAvailableSource()
            audioEngine.refreshRouteSnapshot()
        } catch {
            startupError = error.localizedDescription
        }
    }

    func recoverAudio() {
        do {
            try audioEngine.start()
            instrumentRouter.allNotesOff()
        } catch {
            startupError = error.localizedDescription
        }
    }

    func updateMasterVolume(_ volume: Float) {
        settings.masterVolume = volume
        audioEngine.setMasterVolume(volume)
    }

    func updateMIDIChannel(_ channel: UInt8) {
        settings.midiChannel = channel
        instrumentRouter.setMIDIChannelFilter(channel)
    }

    func setModulation(_ value: Float) {
        instrumentRouter.setModulation(value)
    }

    func setPitchBend(_ value: Float) {
        instrumentRouter.setPitchBend(value)
    }

    func updateTransposeSemitones(_ semitones: Int) {
        let clamped = max(-12, min(12, semitones))
        settings.transposeSemitones = clamped
        instrumentRouter.setTransposeSemitones(clamped)
    }

    func padVolume(for pad: BundledPad) -> Float {
        settings.bundledPadVolumes[pad.id] ?? 1.0
    }

    func setPadVolume(_ volume: Float, for pad: BundledPad) {
        settings.bundledPadVolumes[pad.id] = max(0, min(1, volume))
        if isPadSelected(pad) {
            instrumentRouter.setInstrumentVolume(volume)
        }
    }

    func layerVolume(forLayerPadID layerPadID: String, in layeredPad: BundledPad) -> Float {
        if let stored = settings.layeredPadLayerVolumes[layeredPad.id]?[layerPadID] {
            return stored
        }
        return layeredPad.layers?.first { $0.padID == layerPadID }?.volume ?? 1.0
    }

    func setLayerVolume(_ volume: Float, forLayerPadID layerPadID: String, in layeredPad: BundledPad) {
        let clamped = max(0, min(1, volume))
        var layers = settings.layeredPadLayerVolumes[layeredPad.id] ?? [:]
        layers[layerPadID] = clamped
        settings.layeredPadLayerVolumes[layeredPad.id] = layers
        if isPadSelected(layeredPad) {
            instrumentRouter.setLayerVolume(layerPadID: layerPadID, volume: clamped)
        }
    }

    func layerVolumeOverrides(for layeredPad: BundledPad) -> [String: Float] {
        guard let specs = layeredPad.layers else { return [:] }
        return Dictionary(uniqueKeysWithValues: specs.map { spec in
            (spec.padID, layerVolume(forLayerPadID: spec.padID, in: layeredPad))
        })
    }

    var selectedInstrumentVolume: Float {
        if case .bundled(let pad) = instrumentRouter.selectedInstrument {
            return padVolume(for: pad)
        }
        return 1.0
    }

    func setSelectedInstrumentVolume(_ volume: Float) {
        if case .bundled(let pad) = instrumentRouter.selectedInstrument {
            setPadVolume(volume, for: pad)
        }
    }

    func canUsePad(_ pad: BundledPad) -> Bool {
        true
    }

    func selectBundledPad(_ pad: BundledPad) {
        guard canUsePad(pad) else { return }
        instrumentRouter.selectBundled(pad, layerVolumeOverrides: layerVolumeOverrides(for: pad))
        instrumentRouter.setInstrumentVolume(padVolume(for: pad))
        markLiveSetDirty()
    }

    func previewBundledPad(_ pad: BundledPad) {
        guard canUsePad(pad) else { return }
        selectBundledPad(pad)
        instrumentRouter.playPreviewNote()
    }

    func isPadSelected(_ pad: BundledPad) -> Bool {
        if case .bundled(let selected) = instrumentRouter.selectedInstrument {
            return selected.id == pad.id
        }
        return false
    }

    // MARK: - Live Sets

    func suggestedLiveSetName() -> String {
        let prefix = "Live Set"
        let existingNumbers = liveSets.compactMap { set -> Int? in
            guard set.name.hasPrefix(prefix) else { return nil }
            let suffix = set.name.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
            return Int(suffix)
        }
        let nextNumber = (existingNumbers.max() ?? 0) + 1
        return "\(prefix) \(nextNumber)"
    }

    func saveActiveLiveSet() {
        guard let activeLiveSetID,
              let index = liveSets.firstIndex(where: { $0.id == activeLiveSetID }) else { return }
        let selectedPadID = currentSelectedBundledPadID()
        liveSets[index] = LiveSet.from(
            name: liveSets[index].name,
            settings: settings,
            selectedBundledPadID: selectedPadID
        )
        liveSets[index].id = activeLiveSetID
        persistLiveSets()
        liveSetIsDirty = false
    }

    func createLiveSet(named name: String) {
        if liveSetIsDirty {
            saveActiveLiveSet()
        }
        let set = LiveSet(name: name)
        liveSets.append(set)
        activeLiveSetID = set.id
        applyLiveSet(set)
        persistLiveSets()
    }

    func selectLiveSet(id: UUID) {
        guard id != activeLiveSetID,
              let set = liveSets.first(where: { $0.id == id }) else { return }
        if liveSetIsDirty {
            saveActiveLiveSet()
        }
        activeLiveSetID = id
        applyLiveSet(set)
        persistLiveSets()
        applyActiveLiveSetSelection()
    }

    func addBundledPadToActiveLiveSet(_ pad: BundledPad) {
        guard canUsePad(pad) else { return }
        if !settings.favoriteBundledPadIDs.contains(pad.id) {
            settings.favoriteBundledPadIDs.append(pad.id)
            markLiveSetDirty()
        }
    }

    private func applyLiveSet(_ set: LiveSet) {
        isApplyingLiveSet = true
        set.apply(to: &settings)
        isApplyingLiveSet = false
        liveSetIsDirty = false
    }

    func applyActiveLiveSetSelection() {
        suppressLiveSetDirty = true
        defer { suppressLiveSetDirty = false }

        guard let set = activeLiveSet else {
            selectBundledPad(BundledPad.defaultPad)
            return
        }

        if let padID = set.selectedBundledPadID,
           let pad = BundledPad.pad(withID: padID, proUnlocked: proExpansionUnlocked) {
            selectBundledPad(pad)
            return
        }

        if let firstPad = favoriteBundledPads().first {
            selectBundledPad(firstPad)
            return
        }

        selectBundledPad(BundledPad.defaultPad)
    }

    private func markLiveSetDirty() {
        if !isApplyingLiveSet, !suppressLiveSetDirty {
            liveSetIsDirty = true
        }
    }

    private func currentSelectedBundledPadID() -> String? {
        if case .bundled(let pad) = instrumentRouter.selectedInstrument {
            return pad.id
        }
        return nil
    }

    // MARK: - Favorites

    func isFavorite(pad: BundledPad) -> Bool {
        settings.favoriteBundledPadIDs.contains(pad.id)
    }

    func toggleFavorite(pad: BundledPad) {
        if let index = settings.favoriteBundledPadIDs.firstIndex(of: pad.id) {
            settings.favoriteBundledPadIDs.remove(at: index)
        } else {
            settings.favoriteBundledPadIDs.append(pad.id)
        }
    }

    func favoriteBundledPads() -> [BundledPad] {
        BundledPad.pads(withIDs: settings.favoriteBundledPadIDs, proUnlocked: proExpansionUnlocked)
    }

    var userSoundPads: [BundledPad] {
        customLayerStacks.map { $0.asPad() }
            + importedSoundFonts.map { $0.asPad() }
            + recordedSampleSounds.map { $0.asPad() }
    }

    func customLayerStack(for pad: BundledPad) -> CustomLayerStack? {
        customLayerStacks.first { $0.padID == pad.id }
    }

    func importedSoundFont(for pad: BundledPad) -> ImportedSoundFont? {
        importedSoundFonts.first { $0.padID == pad.id }
    }

    // MARK: - Custom layer stacks

    func saveCustomLayerStack(id: UUID?, name: String, layers: [CustomLayer]) throws {
        let validated = try UserSoundLibrary.validateStack(name: name, layers: layers)
        if let id, let index = customLayerStacks.firstIndex(where: { $0.id == id }) {
            customLayerStacks[index].name = validated.name
            customLayerStacks[index].layers = validated.layers
        } else {
            customLayerStacks.append(
                CustomLayerStack(id: id ?? UUID(), name: validated.name, layers: validated.layers)
            )
        }
        try persistUserSounds()
        reloadSelectedUserSoundIfNeeded()
    }

    func deleteCustomLayerStack(id: UUID) {
        guard let stack = customLayerStacks.first(where: { $0.id == id }) else { return }
        customLayerStacks.removeAll { $0.id == id }
        removeUserSoundFromLiveSets(padID: stack.padID)
        try? persistUserSounds()
    }

    // MARK: - Imported SoundFonts

    @discardableResult
    func importSoundFont(from url: URL) throws -> ImportedSoundFont {
        do {
            let imported = try UserSoundLibrary.importSoundFont(from: url)
            importedSoundFonts.append(imported)
            try persistUserSounds()
            userSoundError = nil
            return imported
        } catch {
            userSoundError = error.localizedDescription
            throw error
        }
    }

    func renameImportedSoundFont(id: UUID, name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw UserSoundLibraryError.emptyName }
        guard let index = importedSoundFonts.firstIndex(where: { $0.id == id }) else { return }
        importedSoundFonts[index].name = trimmed
        try persistUserSounds()
        reloadSelectedUserSoundIfNeeded()
    }

    func selectImportedPreset(id: UUID, preset: SoundFontPreset) throws {
        guard let index = importedSoundFonts.firstIndex(where: { $0.id == id }) else { return }
        guard importedSoundFonts[index].presets.contains(preset) else { return }
        importedSoundFonts[index].selectedPreset = preset
        try persistUserSounds()
        reloadSelectedUserSoundIfNeeded()
    }

    func deleteImportedSoundFont(id: UUID) {
        guard let imported = importedSoundFonts.first(where: { $0.id == id }) else { return }
        importedSoundFonts.removeAll { $0.id == id }
        UserSoundLibrary.deleteImportedFile(named: imported.fileName)
        removeUserSoundFromLiveSets(padID: imported.padID)
        try? persistUserSounds()
    }

    // MARK: - Recorded samples

    func saveRecordedSound(name: String, rootNote: UInt8, recordingURL: URL) async throws {
        let recorded = try await Task.detached(priority: .userInitiated) {
            try UserSoundLibrary.createRecordedSound(
                name: name,
                rootNote: rootNote,
                recordingURL: recordingURL
            )
        }.value
        recordedSampleSounds.append(recorded)
        try persistUserSounds()
        recoverAudio()
        applyActiveLiveSetSelection()
    }

    func renameRecordedSound(id: UUID, name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw UserSoundLibraryError.emptyName }
        guard let index = recordedSampleSounds.firstIndex(where: { $0.id == id }) else { return }
        recordedSampleSounds[index].name = trimmed
        try persistUserSounds()
        reloadSelectedUserSoundIfNeeded()
    }

    func deleteRecordedSound(id: UUID) {
        guard let recorded = recordedSampleSounds.first(where: { $0.id == id }) else { return }
        recordedSampleSounds.removeAll { $0.id == id }
        UserSoundLibrary.deleteRecordedFolder(named: recorded.folderName)
        removeUserSoundFromLiveSets(padID: recorded.padID)
        try? persistUserSounds()
    }

    private func loadUserSounds() {
        let snapshot = UserSoundLibrary.load()
        customLayerStacks = snapshot.stacks
        importedSoundFonts = snapshot.imports
        recordedSampleSounds = snapshot.recordings
        UserSoundCatalog.replace(userSoundPads)
    }

    private func persistUserSounds() throws {
        try UserSoundLibrary.save(
            UserSoundLibrarySnapshot(
                stacks: customLayerStacks,
                imports: importedSoundFonts,
                recordings: recordedSampleSounds
            )
        )
        objectWillChange.send()
    }

    private func reloadSelectedUserSoundIfNeeded() {
        guard case .bundled(let selected) = instrumentRouter.selectedInstrument,
              selected.isUserSound,
              let pad = BundledPad.pad(withID: selected.id, proUnlocked: proExpansionUnlocked) else {
            return
        }
        selectBundledPad(pad)
    }

    private func removeUserSoundFromLiveSets(padID: String) {
        settings.favoriteBundledPadIDs.removeAll { $0 == padID }
        settings.bundledPadVolumes[padID] = nil
        settings.layeredPadLayerVolumes[padID] = nil
        for index in liveSets.indices {
            liveSets[index].favoriteBundledPadIDs.removeAll { $0 == padID }
            liveSets[index].bundledPadVolumes[padID] = nil
            liveSets[index].layeredPadLayerVolumes[padID] = nil
            if liveSets[index].selectedBundledPadID == padID {
                liveSets[index].selectedBundledPadID = liveSets[index].favoriteBundledPadIDs.first
            }
        }
        persistLiveSets()
        if case .bundled(let selected) = instrumentRouter.selectedInstrument, selected.id == padID {
            applyActiveLiveSetSelection()
        }
    }

    private func loadLiveSets() {
        let defaults = UserDefaults.standard

        if let data = defaults.data(forKey: Self.liveSetsKey),
           let decoded = try? JSONDecoder().decode([LiveSet].self, from: data),
           !decoded.isEmpty {
            liveSets = decoded.map(Self.replacingSupersededDefaultFavorites)
            if liveSets != decoded {
                persistLiveSets()
            }
        } else {
            loadLegacyPerformanceSettings()
            let migrated = LiveSet.from(
                name: "My Live Set",
                settings: settings,
                selectedBundledPadID: BundledPad.defaultPad.id
            )
            liveSets = [migrated]
            persistLiveSets()
        }

        if let activeIDString = defaults.string(forKey: Self.activeLiveSetKey),
           let activeID = UUID(uuidString: activeIDString),
           liveSets.contains(where: { $0.id == activeID }) {
            activeLiveSetID = activeID
        } else {
            activeLiveSetID = liveSets.first?.id
        }

        if let set = activeLiveSet {
            applyLiveSet(set)
        }

        if defaults.object(forKey: Self.transposeKey) != nil {
            settings.transposeSemitones = max(-12, min(12, defaults.integer(forKey: Self.transposeKey)))
        }
    }

    private func loadLegacyPerformanceSettings() {
        let defaults = UserDefaults.standard
        if let bundledIDs = defaults.stringArray(forKey: Self.favoritesKey) {
            settings.favoriteBundledPadIDs = Self.normalizeFavoritePadIDs(bundledIDs)
        }
        if settings.favoriteBundledPadIDs.isEmpty
            || Self.isSupersededDefaultFavoriteList(settings.favoriteBundledPadIDs) {
            settings.favoriteBundledPadIDs = BundledPad.defaultFavoritePadIDs
        }
        if let volumes = defaults.dictionary(forKey: Self.bundledVolumesKey) as? [String: Float] {
            settings.bundledPadVolumes = volumes
        }
        if let layeredVolumes = defaults.dictionary(forKey: Self.layeredLayerVolumesKey) as? [String: [String: Double]] {
            settings.layeredPadLayerVolumes = layeredVolumes.mapValues { layerDict in
                layerDict.mapValues { Float($0) }
            }
        }
    }

    private func persistLiveSets() {
        let defaults = UserDefaults.standard
        if let data = try? JSONEncoder().encode(liveSets) {
            defaults.set(data, forKey: Self.liveSetsKey)
        }
        defaults.set(activeLiveSetID?.uuidString, forKey: Self.activeLiveSetKey)
    }

    private func persistTranspose() {
        UserDefaults.standard.set(settings.transposeSemitones, forKey: Self.transposeKey)
    }

    private static func replacingSupersededDefaultFavorites(_ set: LiveSet) -> LiveSet {
        var updated = set
        let mappedIDs = set.favoriteBundledPadIDs.map { legacyFavoritePadIDs[$0] ?? $0 }
        updated.favoriteBundledPadIDs = normalizeFavoritePadIDs(set.favoriteBundledPadIDs)
        guard isSupersededDefaultFavoriteList(mappedIDs) else {
            return updated
        }
        updated.favoriteBundledPadIDs = BundledPad.defaultFavoritePadIDs
        if let selected = updated.selectedBundledPadID,
           !BundledPad.defaultFavoritePadIDs.contains(selected) {
            updated.selectedBundledPadID = BundledPad.defaultPad.id
        }
        return updated
    }

    private static func isSupersededDefaultFavoriteList(_ ids: [String]) -> Bool {
        let mappedSet = Set(ids)
        if BundledPad.supersededDefaultFavoritePadIDSets.contains(mappedSet) {
            return true
        }
        let existingSet = Set(normalizeFavoritePadIDs(ids))
        return BundledPad.supersededDefaultFavoritePadIDSets.contains { superseded in
            let remaining = Set(superseded.filter { BundledPad.pad(withID: $0) != nil || ProExpansionCatalog.pad(withID: $0) != nil })
            return remaining.count >= 5 && existingSet == remaining
        }
    }

    private static func normalizeFavoritePadIDs(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.compactMap { id in
            let migrated = legacyFavoritePadIDs[id] ?? id
            let exists = BundledPad.pad(withID: migrated) != nil
                || ProExpansionCatalog.pad(withID: migrated) != nil
                || UserSoundCatalog.pad(withID: migrated) != nil
            guard exists, !seen.contains(migrated) else { return nil }
            seen.insert(migrated)
            return migrated
        }
    }
}
