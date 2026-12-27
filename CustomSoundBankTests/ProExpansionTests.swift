import XCTest
@testable import CustomSoundBank

final class ProExpansionTests: XCTestCase {
    private static let expectedFreeCounts: [PadCategory: Int] = [
        .piano: 8,
        .woodwind: 16,
        .musicBox: 7,
        .organ: 10,
        .guitar: 8,
        .bass: 5,
        .strings: 11,
        .choir: 4,
        .brass: 8,
        .synthLead: 8,
        .synthPad: 7,
        .ethnic: 7,
        .percussion: 8,
    ]

    func testFreeCatalogCountUnchanged() {
        let catalog = BundledPad.catalog
        XCTAssertEqual(BundledPad.freeInstrumentCount, catalog.count)
        XCTAssertEqual(Set(catalog.map(\.id)).count, catalog.count, "Free catalog pad ids must be unique")
        XCTAssertTrue(catalog.allSatisfy { !$0.isProOnly })
        XCTAssertEqual(catalog.count, 107)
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

    func testBuiltInSoundCountIs120() {
        XCTAssertEqual(BundledPad.catalog.count, 107)
        XCTAssertEqual(ProExpansionCatalog.pads.count, 13)
        XCTAssertEqual(BundledPad.accessibleCatalog(proUnlocked: true).count, 120)
    }

    func testProductIdentifier() {
        XCTAssertEqual(IAPProductIDs.monthly, "com.pinkpurplered.CustomSoundBank.unlock")
        XCTAssertEqual(IAPProductIDs.legacyProExpansion, "com.pinkpurplered.CustomSoundBank.pro.expansion")
    }

    func testTrialLastsThreeDays() {
        XCTAssertEqual(TrialAccess.trialDays, 3)
    }

    func testDefaultLiveFavoritesAreTheThreeStarterSounds() {
        XCTAssertEqual(
            BundledPad.defaultFavoritePadIDs,
            ["piano_grand", "organ_rock", "strings_ensemble"]
        )
        XCTAssertEqual(BundledPad.pad(withID: "piano_grand")?.displayName, "Grand Piano")
        XCTAssertEqual(BundledPad.pad(withID: "organ_rock")?.displayName, "Rock Organ")
        XCTAssertEqual(BundledPad.pad(withID: "strings_ensemble")?.displayName, "String Ensemble")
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