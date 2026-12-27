import XCTest
@testable import CustomSoundBank

final class ProExpansionTests: XCTestCase {
    private static let expectedFreeCounts: [PadCategory: Int] = [
        .piano: 10,
        .woodwind: 17,
        .musicBox: 8,
        .organ: 10,
        .guitar: 8,
        .bass: 8,
        .strings: 12,
        .choir: 4,
        .brass: 8,
        .synthLead: 8,
        .synthPad: 8,
        .ethnic: 8,
        .percussion: 8,
    ]

    func testFreeCatalogCountUnchanged() {
        let catalog = BundledPad.catalog
        XCTAssertEqual(BundledPad.freeInstrumentCount, catalog.count)
        XCTAssertEqual(Set(catalog.map(\.id)).count, catalog.count, "Free catalog pad ids must be unique")
        XCTAssertTrue(catalog.allSatisfy { !$0.isProOnly })
        XCTAssertEqual(catalog.count, 117)
        for category in PadCategory.allCases {
            let actual = catalog.filter { $0.category == category }.count
            XCTAssertEqual(actual, Self.expectedFreeCounts[category] ?? 0, category.rawValue)
        }
    }

    func testProPadsAreGated() {
        XCTAssertEqual(BundledPad.proInstrumentCount, ProExpansionCatalog.pads.count)
        XCTAssertTrue(ProExpansionCatalog.pads.allSatisfy(\.isProOnly))
        XCTAssertTrue(ProExpansionCatalog.pads.allSatisfy { BundledPad.catalog.contains($0) == false })
    }

    func testPadLookupIncludesGigStacksWithoutPurchase() {
        let proID = ProExpansionCatalog.pads[0].id
        XCTAssertNotNil(BundledPad.pad(withID: proID, proUnlocked: false))
        XCTAssertNotNil(BundledPad.pad(withID: proID, proUnlocked: true))
        XCTAssertNotNil(BundledPad.pad(withID: "piano_grand", proUnlocked: false))
    }

    func testAccessibleCatalogIncludesEveryBuiltInSound() {
        let freeCount = BundledPad.catalog.count
        XCTAssertEqual(
            BundledPad.accessibleCatalog(proUnlocked: false).count,
            freeCount + ProExpansionCatalog.pads.count
        )
        XCTAssertEqual(
            BundledPad.accessibleCatalog(proUnlocked: true).count,
            freeCount + ProExpansionCatalog.pads.count
        )
    }

    func testGigPresetsResolvePadsWhenProUnlocked() {
        for preset in ProExpansionCatalog.gigPresets {
            let resolved = preset.resolvedFavoritePads(proUnlocked: true)
            XCTAssertEqual(resolved.map(\.id), preset.favoritePadIDs, preset.id)
            XCTAssertTrue(resolved.allSatisfy { pad in
                BundledPad.catalog.contains(pad) || pad.isProOnly
            })
        }
    }

    func testGigPresetTemplateBuildsLiveSet() {
        let preset = ProExpansionCatalog.gigPresets[0]
        let liveSet = preset.makeLiveSet()
        XCTAssertEqual(liveSet.name, preset.name)
        XCTAssertEqual(liveSet.favoriteBundledPadIDs, preset.favoritePadIDs)
    }

    func testProductIdentifier() {
        XCTAssertEqual(IAPProductIDs.monthly, "com.pinkpurplered.CustomSoundBank.unlock")
        XCTAssertEqual(IAPProductIDs.legacyProExpansion, "com.pinkpurplered.CustomSoundBank.pro.expansion")
    }

    func testTrialLastsThreeDays() {
        XCTAssertEqual(TrialAccess.trialDays, 3)
    }
}

final class SoundFontFileTests: XCTestCase {
    func testRejectsNonSoundFontPayload() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("not-a-bank.sf2")
        try Data("version https://git-lfs.github.com/spec/v1\n".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertThrowsError(try SoundFontFile.validate(at: url))
    }

    func testAcceptsRIFFSoundFontHeader() throws {
        var header = Data("RIFF".utf8)
        header.append(contentsOf: [0, 0, 0, 0])
        header.append(Data("sfbk".utf8))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tiny.sf2")
        try header.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertNoThrow(try SoundFontFile.validate(at: url))
    }
}