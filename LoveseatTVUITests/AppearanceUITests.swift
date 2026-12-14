// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// The address step, a failure, About and the tab bar at the largest accessibility text size
/// (a system user default, passed at launch) and in light appearance (`XCUIDevice`).
final class AppearanceUITests: LoveseatUITestCase {
    @MainActor
    private func attachScreens(_ suffix: String, arguments: [String]) {
        launch(arguments)
        waitFor("Find your server")
        snap("20 address step, \(suffix)")
    }

    @MainActor
    private func failureScreen(_ suffix: String, arguments: [String]) {
        launchAndSubmit("https://" + TestServer.closedPort, arguments)
        waitFor(ScreenText.couldntConnect)
        snap("21 failure, \(suffix)")
    }

    @MainActor
    private func aboutAndTabs(_ suffix: String, arguments: [String]) {
        reachTabs(arguments)
        snap("22 tab bar, \(suffix)")
        for _ in 0..<6 { press(.right) }
        enterSettingsSidebar()
        chooseSettingsRow("About")
        attachTree("about tree, \(suffix)")
        waitFor("This product uses the TMDB API")
        snap("r5 23 about, \(suffix)")
    }

    @MainActor
    func testLargestTextAddressStep() {
        attachScreens("largest text", arguments: Self.largestText)
    }

    @MainActor
    func testLargestTextFailure() {
        failureScreen("largest text", arguments: Self.largestText)
    }

    @MainActor
    func testLargestTextAboutAndTabs() {
        aboutAndTabs("largest text", arguments: Self.largestText)
    }

    @MainActor
    func testLightAddressStep() {
        XCUIDevice.shared.appearance = .light
        attachScreens("light", arguments: [])
    }

    @MainActor
    func testLightFailure() {
        XCUIDevice.shared.appearance = .light
        failureScreen("light", arguments: [])
    }

    @MainActor
    func testLightAboutAndTabs() {
        XCUIDevice.shared.appearance = .light
        aboutAndTabs("light", arguments: [])
    }
}
