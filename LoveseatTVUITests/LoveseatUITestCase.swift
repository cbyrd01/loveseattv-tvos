// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Launches LoveseatTV, drives it with the Siri Remote and typed text, and attaches screenshots.
/// The app has no test hooks: everything goes through the remote and the keyboard.
class LoveseatUITestCase: XCTestCase {
    @MainActor lazy var app = XCUIApplication()

    /// The device's appearance before the test, put back afterwards.
    private var savedAppearance = XCUIDevice.Appearance.unspecified

    override func setUp() async throws {
        continueAfterFailure = false
        let current = await MainActor.run { XCUIDevice.shared.appearance }
        savedAppearance = current
    }

    /// Puts the appearance back and, for a failed test, attaches the accessibility tree, for
    /// working out why a lookup failed.
    @MainActor
    override func tearDown() async throws {
        if (testRun?.failureCount ?? 0) > 0 {
            attach(XCTAttachment(string: app.debugDescription), named: "accessibility tree")
        }
        XCUIDevice.shared.appearance = savedAppearance
    }
}

extension LoveseatUITestCase {
    /// Launch arguments for the largest accessibility text size, a system setting.
    static let largestText = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]

    @MainActor
    func launch(_ arguments: [String] = []) {
        app.launchArguments = arguments
        app.launch()
    }

    // MARK: Screenshots

    @MainActor
    func snap(_ name: String) {
        attach(XCTAttachment(screenshot: app.screenshot()), named: name)
    }

    /// Keeps `attachment` in the result bundle under `name`.
    func attach(_ attachment: XCTAttachment, named name: String) {
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: Remote

    @MainActor
    func press(_ button: XCUIRemote.Button) {
        XCUIRemote.shared.press(button)
    }

    @MainActor
    func select() {
        press(.select)
    }

    /// Types an address on the address step and submits it with Continue. The field keeps what
    /// was typed before, so `replacing` is that text, deleted first.
    @MainActor
    func submit(_ address: String, replacing previous: String = "") {
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "address field")
        select()
        let erase = String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count)
        app.typeText(erase + address + "\n")
    }

    // MARK: Waiting and focus

    @MainActor
    @discardableResult
    func waitFor(_ text: String, timeout: TimeInterval = 15) -> XCUIElement {
        let element = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", text))
            .firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\"\(text)\" on screen")
        return element
    }

    @MainActor
    func assertFocused(_ element: XCUIElement, _ what: String) {
        XCTAssertTrue(element.waitForExistence(timeout: 5), "\(what) exists")
        let focused = NSPredicate(format: "hasFocus == true")
        let result = XCTWaiter().wait(
            for: [expectation(for: focused, evaluatedWith: element)], timeout: 5)
        XCTAssertEqual(result, .completed, "\(what) has focus")
    }
}
