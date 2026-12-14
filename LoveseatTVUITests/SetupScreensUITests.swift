// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Every setup screen, with focus checked where it matters. Titles come from `SetupMessages`
/// and the setup views.
final class SetupScreensUITests: LoveseatUITestCase {
    @MainActor
    func testAddressStepEmpty() {
        launch()
        waitFor(ScreenText.findYourServer)
        assertFocused(app.textFields.firstMatch, "address field")
        snap("01 address step")
    }

    @MainActor
    func testAddressError() {
        launchAndSubmit("ftp://x")
        waitFor("Use an address that starts with")
        waitFor(ScreenText.findYourServer)
        assertFocused(app.textFields.firstMatch, "address field")
        snap("02 address error")
    }

    @MainActor
    func testChecking() {
        launchAndSubmit(TestServer.address(.slow, scheme: "http://"))
        waitFor("Checking")
        assertFocused(button(ScreenText.cancel), "Cancel")
        snap("03 checking")
        // Cancel, so the slow request doesn't run into the next test.
        select()
        waitFor(ScreenText.findYourServer)
    }

    @MainActor
    func testOfferHTTP() {
        launchAndSubmit(TestServer.address(.ok))
        waitFor(ScreenText.useHTTPQuestion)
        waitFor("Your server didn")
        assertFocused(button(ScreenText.changeAddress), "Change Address")
        snap("04 offer http")
    }

    @MainActor
    func testFound() {
        reachFound()
        waitFor("Found your server, version 0.1.0.")
        waitFor("Not encrypted on your network.")
        assertFocused(button(ScreenText.continueButton), "Continue")
        snap("05 found")
    }
}
