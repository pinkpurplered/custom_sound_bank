import AVFoundation
import XCTest
@testable import CustomSoundBank

final class CustomSoundFunctionTests: XCTestCase {
    override func tearDown() {
        UserSoundCatalog.replace([])
        super.tearDown()
    }

    func testLayerStackRequiresTwoToFourBundledInstruments() {
        XCTAssertThrowsError(
            try UserSoundLibrary.validateStack(
                name: "Too Small",
                layers: [CustomLayer(padID: "piano_grand", volume: 1)]
            )
        )
        XCTAssertThrowsError(
            try UserSoundLibrary.validateStack(
                name: "Too Big",
                layers: [
                    CustomLayer(padID: "piano_grand", volume: 1),
                    CustomLayer(padID: "strings_ensemble", volume: 0.6),
                    CustomLayer(padID: "synth_pad_warm", volume: 0.4),
                    CustomLayer(padID: "organ_church", volume: 0.3),
                    CustomLayer(padID: "wood_flute", volume: 0.2),
                ]
            )
        )
        XCTAssertNoThrow(
            try UserSoundLibrary.validateStack(
                name: "Keys Pad",
                layers: [
                    CustomLayer(padID: "piano_grand", volume: 1),
                    CustomLayer(padID: "strings_ensemble", volume: 0.65),
                ]
            )
        )
    }

    func testLayerStackRejectsLayeredAndDuplicateInstruments() {
        XCTAssertThrowsError(
            try UserSoundLibrary.validateStack(
                name: "Nested",
                layers: [
                    CustomLayer(padID: "piano_strings_layer", volume: 1),
                    CustomLayer(padID: "piano_grand", volume: 1),
                ]
            )
        )
        XCTAssertThrowsError(
            try UserSoundLibrary.validateStack(
                name: "Dupes",
                layers: [
                    CustomLayer(padID: "piano_grand", volume: 1),
                    CustomLayer(padID: "piano_grand", volume: 0.5),
                ]
            )
        )
    }

    func testCustomStackBecomesPlayablePad() throws {
        let validated = try UserSoundLibrary.validateStack(
            name: "Worship Keys",
            layers: [
                CustomLayer(padID: "piano_epiano", volume: 1),
                CustomLayer(padID: "synth_pad_warm", volume: 0.4),
            ]
        )
        let stack = CustomLayerStack(id: UUID(), name: validated.name, layers: validated.layers)
        let pad = stack.asPad()
        XCTAssertTrue(pad.isUserSound)
        XCTAssertTrue(pad.isLayered)
        XCTAssertEqual(pad.layers?.count, 2)
        XCTAssertFalse(pad.isProOnly)
        UserSoundCatalog.replace([pad])
        XCTAssertEqual(BundledPad.pad(withID: pad.id, proUnlocked: false)?.displayName, "Worship Keys")
    }

    func testImportedSoundFontRejectsBadHeader() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("bad-import.sf2")
        try Data("not a soundfont".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertThrowsError(try UserSoundLibrary.importSoundFont(from: url))
    }

    func testPresetParserReadsMultiplePresets() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("two-presets.sf2")
        try Self.makeSoundFont(presets: [
            ("Piano", 0, 0),
            ("Strings", 48, 0),
        ]).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let presets = try SoundFontPresetParser.presets(at: url)
        XCTAssertEqual(presets.map(\.name), ["Piano", "Strings"])
        XCTAssertEqual(presets.map(\.program), [0, 48])
    }

    func testImportedPadLookupDoesNotRequirePro() {
        let imported = ImportedSoundFont(
            id: UUID(),
            name: "My Piano",
            fileName: "demo.sf2",
            selectedPreset: SoundFontPreset(name: "Piano", program: 0, bank: 0),
            presets: [SoundFontPreset(name: "Piano", program: 0, bank: 0)]
        )
        let pad = imported.asPad()
        UserSoundCatalog.replace([pad])
        XCTAssertEqual(BundledPad.pad(withID: pad.id, proUnlocked: false)?.importedSoundFontFileName, "demo.sf2")
        XCTAssertFalse(pad.isProOnly)
    }

    func testFreeCatalogCountStill117() {
        XCTAssertEqual(BundledPad.catalog.count, 117)
        XCTAssertEqual(BundledPad.freeInstrumentCount, 117)
    }

    func testDefaultRecordedRootIsMiddleC() {
        XCTAssertEqual(PitchShiftGenerator.defaultRootNote, 60)
    }

    func testPitchShiftOctaveHalvesSampleLength() throws {
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let frames: AVAudioFrameCount = 4_410
        let source = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        source.frameLength = frames
        let channel = source.floatChannelData![0]
        for i in 0..<Int(frames) {
            channel[i] = sin(Float(i) * 0.1)
        }

        let shifted = try PitchShiftGenerator.resample(source, from: 60, to: 72)
        XCTAssertEqual(Int(shifted.frameLength), 2_205)
    }

    func testPitchGenerationWritesKeyboardRange() throws {
        let sourceURL = FileManager.default.temporaryDirectory.appendingPathComponent("csb-src-\(UUID().uuidString).caf")
        let outputDir = FileManager.default.temporaryDirectory.appendingPathComponent("csb-gen-\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.removeItem(at: sourceURL)
            try? FileManager.default.removeItem(at: outputDir)
        }

        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let frames: AVAudioFrameCount = 2_205
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let channel = buffer.floatChannelData![0]
        for i in 0..<Int(frames) {
            channel[i] = sin(Float(i) * 0.08)
        }
        let file = try AVAudioFile(forWriting: sourceURL, settings: format.settings)
        try file.write(from: buffer)

        try PitchShiftGenerator.generate(from: sourceURL, rootNote: 60, into: outputDir)
        XCTAssertTrue(FileManager.default.fileExists(atPath: PitchShiftGenerator.sampleURL(note: 0, in: outputDir).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: PitchShiftGenerator.sampleURL(note: 60, in: outputDir).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: PitchShiftGenerator.sampleURL(note: 127, in: outputDir).path))
    }

    func testRecordedPadLookupDoesNotRequirePro() {
        let recorded = RecordedSampleSound(
            id: UUID(),
            name: "My Note",
            rootMIDINote: 60,
            folderName: "demo"
        )
        let pad = recorded.asPad()
        UserSoundCatalog.replace([pad])
        XCTAssertEqual(BundledPad.pad(withID: pad.id, proUnlocked: false)?.recordedSampleFolderName, "demo")
        XCTAssertTrue(pad.isRecordedSample)
        XCTAssertFalse(pad.isProOnly)
    }

    func testLegacyLibrarySnapshotDecodesWithoutRecordings() throws {
        let json = """
        {"stacks":[],"imports":[]}
        """.data(using: .utf8)!
        let snapshot = try JSONDecoder().decode(UserSoundLibrarySnapshot.self, from: json)
        XCTAssertTrue(snapshot.recordings.isEmpty)
    }

    private static func makeSoundFont(presets: [(String, UInt16, UInt16)]) -> Data {
        var phdr = Data()
        for (index, preset) in presets.enumerated() {
            phdr.append(paddedName(preset.0))
            phdr.append(contentsOf: u16(preset.1))
            phdr.append(contentsOf: u16(preset.2))
            phdr.append(contentsOf: u16(UInt16(index)))
            phdr.append(contentsOf: [UInt8](repeating: 0, count: 12))
        }
        phdr.append(paddedName("EOP"))
        phdr.append(contentsOf: [UInt8](repeating: 0, count: 18))

        var pdtaBody = Data("pdta".utf8)
        pdtaBody.append(contentsOf: chunk("phdr", phdr))

        var body = Data("sfbk".utf8)
        body.append(contentsOf: chunk("LIST", pdtaBody))

        var file = Data("RIFF".utf8)
        file.append(contentsOf: u32(UInt32(body.count)))
        file.append(body)
        return file
    }

    private static func chunk(_ id: String, _ payload: Data) -> Data {
        var data = Data(id.utf8)
        data.append(contentsOf: u32(UInt32(payload.count)))
        data.append(payload)
        if payload.count % 2 == 1 {
            data.append(0)
        }
        return data
    }

    private static func paddedName(_ name: String) -> Data {
        var bytes = Array(name.utf8.prefix(20))
        bytes.append(contentsOf: [UInt8](repeating: 0, count: 20 - bytes.count))
        return Data(bytes)
    }

    private static func u16(_ value: UInt16) -> [UInt8] {
        [UInt8(value & 0xFF), UInt8(value >> 8)]
    }

    private static func u32(_ value: UInt32) -> [UInt8] {
        [
            UInt8(value & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 24) & 0xFF),
        ]
    }
}
