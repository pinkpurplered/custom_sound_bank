import XCTest

/// Drives the core review flow while an external `simctl recordVideo` captures the simulator.
final class AppStoreReviewVideoTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAppReviewDemoFlow() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_RESET_STATE"] = "1"
        app.launchEnvironment["UITEST_EXPAND_SETTINGS"] = "1"
        app.launch()
        pause(3)

        // Live tab — preview favorite pads without MIDI hardware.
        tapButton(app, "Grand Piano")
        pause(1.2)
        tapButton(app, "Piano + Strings")
        pause(1.2)
        tapButton(app, "String Ensemble")
        pause(1.2)

        // Settings → on-screen keyboard.
        app.buttons["liveSettingsButton"].tap()
        pause(1.5)

        tapButton(app, "C4")
        pause(0.6)
        tapButton(app, "E4")
        pause(0.6)
        tapButton(app, "G4")
        pause(1.0)

        app.buttons["Done"].tap()
        pause(1.0)

        // Samples tab — browse and preview instruments.
        app.tabBars.buttons["Samples"].tap()
        pause(1.5)
        tapButton(app, "Grand Piano")
        pause(1.5)
        tapButton(app, "Electric Grand")
        pause(1.5)

        app.tabBars.buttons["Live"].tap()
        pause(1.0)
        tapButton(app, "Church Organ")
        pause(1.5)
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }

    private func tapButton(_ app: XCUIApplication, _ title: String) {
        let button = app.buttons[title].firstMatch
        if button.waitForExistence(timeout: 2) {
            button.tap()
            return
        }
        let text = app.staticTexts[title].firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 5), "Missing control: \(title)")
        text.tap()
    }
}
