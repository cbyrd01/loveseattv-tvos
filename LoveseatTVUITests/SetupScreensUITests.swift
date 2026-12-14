// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Every setup screen, with focus checked where it matters. Titles come from `SetupMessages`
/// and the setup views.
final class SetupScreensUITests: LoveseatUITestCase {
    @MainActor
    func testAddressStepEmpty() {
        launch()
        waitFor("Find your server")
        assertFocused(app.textFields.firstMatch, "address field")
        snap("01 address step")
    }

    @MainActor
    func testAddressError() {
        launchAndSubmit("ftp://x")
        waitFor("Use an address that starts with")
        waitFor("Find your server")
        assertFocused(app.textFields.firstMatch, "address field")
        snap("02 address error")
    }

    @MainActor
    func testChecking() {
        launchAndSubmit("http://" + TestServer.address(.slow))
        waitFor("Checking")
        assertFocused(button("Cancel"), "Cancel")
        snap("03 checking")
    }

    @MainActor
    func testOfferHTTP() {
        launchAndSubmit(TestServer.address(.ok))
        waitFor("Use HTTP?")
        waitFor("Your server didn")
        assertFocused(button("Change Address"), "Change Address")
        snap("04 offer http")
    }

    @MainActor
    func testFound() {
        reachFound()
        waitFor("Found your server, version 0.1.0.")
        waitFor("Not encrypted on your network.")
        assertFocused(button("Continue"), "Continue")
        snap("05 found")
    }
}
