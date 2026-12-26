import Foundation

struct CustomLayer: Codable, Equatable, Hashable, Sendable {
    var padID: String
    var volume: Float
}

struct CustomLayerStack: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var layers: [CustomLayer]

    var padID: String { UserSoundLibrary.stackPadID(id) }

    func asPad() -> BundledPad {
        BundledPad(
            id: padID,
            displayName: name,
            category: .synthPad,
            gmProgram: 0,
            layers: layers.map { LayerSpec(padID: $0.padID, volume: $0.volume) },
            isUserSound: true
        )
    }
}

struct ImportedSoundFont: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var fileName: String
    var selectedPreset: SoundFontPreset
    var presets: [SoundFontPreset]

    var padID: String { UserSoundLibrary.importedPadID(id) }

    func asPad() -> BundledPad {
        BundledPad(
            id: padID,
            displayName: name,
            category: .synthPad,
            gmProgram: selectedPreset.program,
            importedSoundFontFileName: fileName,
            soundFontBank: selectedPreset.bank,
            isUserSound: true
        )
    }
}

struct UserSoundLibrarySnapshot: Codable, Equatable, Sendable {
    var stacks: [CustomLayerStack]
    var imports: [ImportedSoundFont]
}

enum UserSoundLibraryError: LocalizedError, Equatable {
    case emptyName
    case layerCount
    case unknownInstrument(String)
    case layeredInstrument(String)
    case duplicateInstrument
    case invalidSoundFont(String)
    case missingImportedFile
    case copyFailed

    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "Enter a name for this sound."
        case .layerCount:
            return "Choose 2 to 4 bundled instruments."
        case .unknownInstrument(let id):
            return "Unknown instrument \(id)."
        case .layeredInstrument(let name):
            return "\(name) is already a layered sound. Choose single bundled instruments."
        case .duplicateInstrument:
            return "Each layer must use a different instrument."
        case .invalidSoundFont(let message):
            return message
        case .missingImportedFile:
            return "The imported SoundFont file is missing."
        case .copyFailed:
            return "Could not copy the SoundFont into app storage."
        }
    }
}

/// Thread-safe pad lookup for custom stacks and imported SoundFonts.
enum UserSoundCatalog {
    private static let lock = NSLock()
    private static var pads: [BundledPad] = []

    static func replace(_ newPads: [BundledPad]) {
        lock.lock()
        pads = newPads
        lock.unlock()
    }

    static func pad(withID id: String) -> BundledPad? {
        lock.lock()
        defer { lock.unlock() }
        return pads.first { $0.id == id }
    }

    static var allPads: [BundledPad] {
        lock.lock()
        defer { lock.unlock() }
        return pads
    }
}

enum UserSoundLibrary {
    static let stackPadIDPrefix = "custom.stack."
    static let importedPadIDPrefix = "imported.sf2."
    static let minLayers = 2
    static let maxLayers = 4

    static func stackPadID(_ id: UUID) -> String {
        "\(stackPadIDPrefix)\(id.uuidString)"
    }

    static func importedPadID(_ id: UUID) -> String {
        "\(importedPadIDPrefix)\(id.uuidString)"
    }

    static func isUserSoundID(_ id: String) -> Bool {
        id.hasPrefix(stackPadIDPrefix) || id.hasPrefix(importedPadIDPrefix)
    }

    static var storageDirectory: URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return root.appendingPathComponent("CustomSoundBank", isDirectory: true)
    }

    static var importedDirectory: URL {
        storageDirectory.appendingPathComponent("ImportedSoundFonts", isDirectory: true)
    }

    static var libraryURL: URL {
        storageDirectory.appendingPathComponent("user-sounds.json")
    }

    static func layerableInstruments() -> [BundledPad] {
        BundledPad.catalog.filter { !$0.isLayered }
    }

    static func validateStack(name: String, layers: [CustomLayer]) throws -> (name: String, layers: [CustomLayer]) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw UserSoundLibraryError.emptyName }
        guard (minLayers...maxLayers).contains(layers.count) else { throw UserSoundLibraryError.layerCount }

        var seen = Set<String>()
        var normalized: [CustomLayer] = []
        for layer in layers {
            guard let pad = BundledPad.catalog.first(where: { $0.id == layer.padID }) else {
                throw UserSoundLibraryError.unknownInstrument(layer.padID)
            }
            if pad.isLayered {
                throw UserSoundLibraryError.layeredInstrument(pad.displayName)
            }
            guard seen.insert(layer.padID).inserted else {
                throw UserSoundLibraryError.duplicateInstrument
            }
            normalized.append(CustomLayer(padID: layer.padID, volume: max(0, min(1, layer.volume))))
        }
        return (trimmed, normalized)
    }

    static func load() -> UserSoundLibrarySnapshot {
        ensureDirectories()
        guard let data = try? Data(contentsOf: libraryURL),
              let snapshot = try? JSONDecoder().decode(UserSoundLibrarySnapshot.self, from: data) else {
            return UserSoundLibrarySnapshot(stacks: [], imports: [])
        }
        let stacks = snapshot.stacks.compactMap { stack -> CustomLayerStack? in
            guard let validated = try? validateStack(name: stack.name, layers: stack.layers) else { return nil }
            return CustomLayerStack(id: stack.id, name: validated.name, layers: validated.layers)
        }
        let imports = snapshot.imports.filter { imported in
            FileManager.default.fileExists(atPath: importedDirectory.appendingPathComponent(imported.fileName).path)
        }
        return UserSoundLibrarySnapshot(stacks: stacks, imports: imports)
    }

    static func save(_ snapshot: UserSoundLibrarySnapshot) throws {
        ensureDirectories()
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: libraryURL, options: [.atomic])
        UserSoundCatalog.replace(snapshot.stacks.map { $0.asPad() } + snapshot.imports.map { $0.asPad() })
    }

    static func resetStorage() {
        try? FileManager.default.removeItem(at: storageDirectory)
        UserSoundCatalog.replace([])
    }

    static func importSoundFont(from sourceURL: URL) throws -> ImportedSoundFont {
        ensureDirectories()
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        do {
            try SoundFontFile.validate(at: sourceURL)
        } catch {
            throw UserSoundLibraryError.invalidSoundFont(error.localizedDescription)
        }

        let id = UUID()
        let fileName = "\(id.uuidString).sf2"
        let destination = importedDirectory.appendingPathComponent(fileName)
        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: sourceURL, to: destination)
        } catch {
            throw UserSoundLibraryError.copyFailed
        }

        do {
            try SoundFontFile.validate(at: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw UserSoundLibraryError.invalidSoundFont(error.localizedDescription)
        }

        let parsed = (try? SoundFontPresetParser.presets(at: destination)) ?? []
        let presets = parsed.isEmpty
            ? [SoundFontPreset(name: "Default", program: 0, bank: 0)]
            : parsed
        let defaultName = sourceURL.deletingPathExtension().lastPathComponent
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return ImportedSoundFont(
            id: id,
            name: defaultName.isEmpty ? "Imported SoundFont" : defaultName,
            fileName: fileName,
            selectedPreset: presets[0],
            presets: presets
        )
    }

    static func deleteImportedFile(named fileName: String) {
        let url = importedDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
    }

    static func ensureDirectories() {
        try? FileManager.default.createDirectory(at: importedDirectory, withIntermediateDirectories: true)
    }
}
