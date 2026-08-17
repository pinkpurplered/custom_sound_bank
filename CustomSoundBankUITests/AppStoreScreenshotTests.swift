import XCTest

final class AppStoreScreenshotTests: XCTestCase {
    private var screenshotsDirectory: String {
        ProcessInfo.processInfo.environment["SCREENSHOTS_DIR"]
            ?? "/Users/pinkredpurple/Documents/custom_sound_bank/fastlane/screenshots/en-US"
    }

    override func setUp() {
        continueAfterFailure = false
    }

    func testGenerateAppStoreScreenshots() throws {
        try captureScreenshot(tab: "live", name: "01-Live")
        try captureScreenshot(tab: "samples", name: "02-Samples")
        try captureScreenshot(tab: "settings", name: "03-Settings")
    }

    private var devicePrefix: String {
        switch UIDevice.current.userInterfaceIdiom {
        case .pad:
            return "iPad-"
        default:
            return "iPhone-"
        }
    }

    private func captureScreenshot(tab: String, name: String) throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_INITIAL_TAB"] = tab
        app.launch()
        sleep(2)
        try saveScreenshot(named: devicePrefix + name)
        app.terminate()
    }

    private func saveScreenshot(named name: String) throws {
        let directory = URL(fileURLWithPath: screenshotsDirectory, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("\(name).png")
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
    }
}
