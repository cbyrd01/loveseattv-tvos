// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Each way the check can fail, with the focus the failure screen is meant to start on.
final class SetupFailuresUITests: LoveseatUITestCase {
    @MainActor
    func testUnreachable() {
        launchAndSubmit("https://" + TestServer.closedPort)
        waitFor(ScreenText.couldntConnect)
        waitFor("Can't reach your server")
        assertFocused(button("Try Again"), "Try Again")
        XCTAssertFalse(button("Change Address").exists, "no Change Address when unreachable")
        snap("06 failure unreachable")
    }

    @MainActor
    func testNotLoveseatTV() {
        launchAndSubmit("http://" + TestServer.address(.html))
        waitFor("Check your server")
        waitFor("Something answered, but it isn")
        assertFocused(button("Try Again"), "Try Again")
        XCTAssertTrue(button("Change Address").exists, "Change Address")
        snap("07 failure not loveseattv")
    }

    @MainActor
    func testUnavailable() {
        launchAndSubmit("http://" + TestServer.address(.unavailable))
        waitFor("Check your server")
        waitFor("Your server (version 0.1.0) is on but not ready")
        assertFocused(button("Try Again"), "Try Again")
        snap("08 failure unavailable")
    }

    @MainActor
    func testIncompatible() {
        launchAndSubmit("http://" + TestServer.address(.incompatible))
        waitFor("Check your server")
        waitFor("Your server is version 9.0.0")
        assertFocused(button("Try Again"), "Try Again")
        XCTAssertTrue(button("Change Address").exists, "Change Address")
        snap("09 failure incompatible")
    }
}
