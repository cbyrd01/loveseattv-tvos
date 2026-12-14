// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// The address step, a failure, Change Address, the tab bar and About at the largest
/// accessibility text size (a system user default, passed at launch) and in light appearance
/// (`XCUIDevice`). One launch per environment walks all of it.
final class AppearanceUITests: LoveseatUITestCase {
    @MainActor
    private func walkThrough(_ environment: String, arguments: [String]) {
        launch(arguments)
        waitFor(ScreenText.findYourServer)
        snap("20 address step, \(environment)")

        submit(TestServer.closedHTTPSAddress)
        waitFor(ScreenText.couldntConnect)
        snap("21 failure, \(environment)")

        press(.down)
        assertFocused(button(ScreenText.changeAddress), ScreenText.changeAddress)
        select()
        waitFor(ScreenText.findYourServer)

        submit(TestServer.address(.ok), replacing: TestServer.closedHTTPSAddress)
        acceptHTTPOffer()
        continueToTabs()
        snap("22 tab bar, \(environment)")

        openSettings()
        enterSettingsSidebar()
        chooseSettingsRow("About")
        waitFor("This product uses the TMDB API")
        snap("23 about, \(environment)")
    }

    @MainActor
    func testLargestText() {
        walkThrough("largest text", arguments: Self.largestText)
    }

    @MainActor
    func testLight() {
        XCUIDevice.shared.appearance = .light
        walkThrough("light", arguments: [])
    }
}
