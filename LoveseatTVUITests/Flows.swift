// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Paths through setup that several tests start from.
extension LoveseatUITestCase {
    /// The element for a button, by its title.
    @MainActor
    func button(_ title: String) -> XCUIElement {
        app.buttons[title]
    }

    /// The Settings sidebar row with exactly this title.
    @MainActor
    func settingsRow(_ title: String) -> XCUIElement {
        app.cells.matching(NSPredicate(format: "label == %@", title)).firstMatch
    }

    /// Presses right `count` times.
    @MainActor
    func pressRight(_ count: Int) {
        for _ in 0..<count { press(.right) }
    }

    /// Types an address, taking the check's result as the test's starting point.
    @MainActor
    func launchAndSubmit(_ address: String, _ arguments: [String] = []) {
        launch(arguments)
        waitFor(ScreenText.findYourServer)
        submit(address)
    }

    /// From the plain-HTTP offer: Use HTTP, then the "Found it" screen.
    @MainActor
    func acceptHTTPOffer() {
        waitFor(ScreenText.useHTTPQuestion)
        press(.down)
        select()
        waitFor(ScreenText.foundIt)
    }

    /// Setup to the "Found it" screen through the plain-HTTP offer: a scheme-less loopback
    /// address fails over HTTPS, then Use HTTP answers.
    @MainActor
    func reachFound(_ arguments: [String] = []) {
        launchAndSubmit(TestServer.address(.ok), arguments)
        acceptHTTPOffer()
    }

    /// From the "Found it" screen: Continue, then the tab bar.
    @MainActor
    func continueToTabs() {
        select()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "tab bar")
    }

    /// Setup to the tab bar: found, then Continue.
    @MainActor
    func reachTabs(_ arguments: [String] = []) {
        reachFound(arguments)
        continueToTabs()
    }

    /// Moves along the tab bar from Tonight to the Settings gear.
    @MainActor
    func openSettings() {
        pressRight(6)
    }

    /// From the tab bar's Settings tab, moves into the sidebar: down lands in the sidebar or
    /// in the detail pane, depending on the layout, and left leads from the pane to the sidebar.
    @MainActor
    func enterSettingsSidebar() {
        let server = settingsRow("Server")
        // The tab's content loads once focus has rested on the gear; down before then does nothing.
        XCTAssertTrue(server.waitForExistence(timeout: 10), "Settings content")
        press(.down)
        if !server.hasFocus { press(.left) }
    }

    /// From the tab bar's Settings tab, moves down the sidebar to the row titled `title` and
    /// selects it.
    @MainActor
    func chooseSettingsRow(_ title: String) {
        let row = settingsRow(title)
        for _ in 0..<8 where !row.hasFocus { press(.down) }
        assertFocused(row, "\(title) row")
        select()
    }
}
