import XCTest
@testable import CustomSoundBank

final class ProExpansionTests: XCTestCase {
    func testFreeCatalogCountUnchanged() {
        XCTAssertEqual(BundledPad.freeInstrumentCount, 114)
        XCTAssertTrue(BundledPad.catalog.allSatisfy { !$0.isProOnly })
    }

    func testProPadsAreGated() {
        XCTAssertEqual(BundledPad.proInstrumentCount, ProExpansionCatalog.pads.count)
        XCTAssertTrue(ProExpansionCatalog.pads.allSatisfy(\.isProOnly))
    }

    func testPadLookupRespectsEntitlement() {
        let proID = ProExpansionCatalog.pads[0].id
        XCTAssertNil(BundledPad.pad(withID: proID, proUnlocked: false))
        XCTAssertNotNil(BundledPad.pad(withID: proID, proUnlocked: true))
        XCTAssertNotNil(BundledPad.pad(withID: "piano_grand", proUnlocked: false))
    }

    func testAccessibleCatalogSize() {
        XCTAssertEqual(BundledPad.accessibleCatalog(proUnlocked: false).count, 114)
        XCTAssertEqual(
            BundledPad.accessibleCatalog(proUnlocked: true).count,
            114 + ProExpansionCatalog.pads.count
        )
    }

    func testGigPresetsResolvePadsWhenProUnlocked() {
        for preset in ProExpansionCatalog.gigPresets {
            let resolved = preset.resolvedFavoritePads(proUnlocked: true)
            XCTAssertFalse(resolved.isEmpty, preset.id)
            XCTAssertTrue(resolved.allSatisfy { $0.isProOnly || ! $0.isProOnly })
        }
    }

    func testGigPresetTemplateBuildsLiveSet() {
        let preset = ProExpansionCatalog.gigPresets[0]
        let liveSet = preset.makeLiveSet()
        XCTAssertEqual(liveSet.name, preset.name)
        XCTAssertEqual(liveSet.favoriteBundledPadIDs, preset.favoritePadIDs)
    }

    func testProductIdentifier() {
        XCTAssertEqual(IAPProductIDs.proExpansion, "com.pinkpurplered.CustomSoundBank.pro.expansion")
    }
}