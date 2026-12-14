// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// The app after setup: the tab bar, Settings with its panes, and search.
final class ShellUITests: LoveseatUITestCase {
    /// Moves along the tab bar from Tonight to the Settings gear.
    @MainActor
    private func openSettings() {
        for _ in 0..<6 { press(.right) }
    }

    @MainActor
    func testTabs() {
        reachTabs()
        assertFocused(app.tabBars.buttons["Tonight"], "Tonight tab")
        waitFor("Your next episodes")
        snap("10 tabs, Tonight focused")
    }

    @MainActor
    func testSettingsServerAndAbout() {
        reachTabs()
        openSettings()
        snap("11 settings tab")
        press(.down)
        waitFor("Server")
        snap("12 settings server pane, focus in the pane")
        press(.menu)
        snap("12c settings after Menu from the pane")
        enterSettingsSidebar()
        chooseSettingsRow("About")
        waitFor("This product uses the TMDB API")
        snap("13 settings about pane")
    }

    @MainActor
    func testSearch() {
        reachTabs()
        for _ in 0..<5 { press(.right) }
        waitFor("Search for movies and shows")
        snap("14 search")
    }
}
