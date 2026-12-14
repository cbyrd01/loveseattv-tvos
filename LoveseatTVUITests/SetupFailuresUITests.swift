// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Each way the check can fail, with the focus the failure screen is meant to start on.
final class SetupFailuresUITests: LoveseatUITestCase {
    @MainActor
    func testUnreachable() {
        launchAndSubmit(TestServer.closedHTTPSAddress)
        waitFor(ScreenText.couldntConnect)
        waitFor("Can't reach your server")
        assertFocused(button(ScreenText.tryAgain), "Try Again")
        XCTAssertTrue(button(ScreenText.changeAddress).exists, "Change Address when unreachable")
        snap("06 failure unreachable")
    }

    @MainActor
    func testNotLoveseatTV() {
        launchAndSubmit(TestServer.address(.html, scheme: "http://"))
        waitFor(ScreenText.checkYourServer)
        waitFor("Something answered, but it isn")
        assertFocused(button(ScreenText.tryAgain), "Try Again")
        XCTAssertTrue(button(ScreenText.changeAddress).exists, "Change Address")
        snap("07 failure not loveseattv")
    }

    @MainActor
    func testUnavailable() {
        launchAndSubmit(TestServer.address(.unavailable, scheme: "http://"))
        waitFor(ScreenText.checkYourServer)
        waitFor("Your server (version 0.1.0) is on but not ready")
        assertFocused(button(ScreenText.tryAgain), "Try Again")
        snap("08 failure unavailable")
    }

    @MainActor
    func testIncompatible() {
        launchAndSubmit(TestServer.address(.incompatible, scheme: "http://"))
        waitFor(ScreenText.checkYourServer)
        waitFor("Your server is version 9.0.0")
        assertFocused(button(ScreenText.tryAgain), "Try Again")
        XCTAssertTrue(button(ScreenText.changeAddress).exists, "Change Address")
        snap("09 failure incompatible")
    }
}
