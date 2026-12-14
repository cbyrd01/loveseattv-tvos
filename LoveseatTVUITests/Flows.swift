// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Paths through setup that several tests start from.
extension LoveseatUITestCase {
    /// The element for a button, by its title.
    @MainActor
    func button(_ title: String) -> XCUIElement {
        app.buttons[title]
    }

    /// Types an address, taking the check's result as the test's starting point.
    @MainActor
    func launchAndSubmit(_ address: String, _ arguments: [String] = []) {
        launch(arguments)
        waitFor("Find your server")
        submit(address)
    }

    /// Setup to the "Found it" screen through the plain-HTTP offer: a scheme-less loopback
    /// address fails over HTTPS, then Use HTTP answers.
    @MainActor
    func reachFound(_ arguments: [String] = []) {
        launchAndSubmit(TestServer.address(.ok), arguments)
        waitFor("Use HTTP?")
        press(.down)
        select()
        waitFor("Found it")
    }

    /// Setup to the tab bar: found, then Continue.
    @MainActor
    func reachTabs(_ arguments: [String] = []) {
        reachFound(arguments)
        select()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "tab bar")
    }

    /// From the tab bar's Settings tab, moves into the sidebar: down lands in the sidebar or
    /// in the detail pane, depending on the layout, and left leads from the pane to the sidebar.
    @MainActor
    func enterSettingsSidebar() {
        let server = app.cells.matching(NSPredicate(format: "label == %@", "Server")).firstMatch
        // The tab's content loads once focus has rested on the gear; down before then does nothing.
        XCTAssertTrue(server.waitForExistence(timeout: 10), "Settings content")
        press(.down)
        if !server.hasFocus { press(.left) }
    }

    /// From the tab bar's Settings tab, moves down the sidebar to the row titled `title` and
    /// selects it.
    @MainActor
    func chooseSettingsRow(_ title: String) {
        let row = app.cells.matching(NSPredicate(format: "label == %@", title)).firstMatch
        for _ in 0..<8 where !row.hasFocus { press(.down) }
        assertFocused(row, "\(title) row")
        select()
    }

    /// Attaches the accessibility tree, for working out why a lookup failed.
    @MainActor
    func attachTree(_ name: String) {
        let attachment = XCTAttachment(string: app.debugDescription)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
