// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.

/// Screen titles and messages the tests look for, copied from the app's setup views and
/// `SetupMessages` (this target doesn't import LoveseatSetup). `waitFor` matches the start of
/// an element's label, so a message may be given by its opening words.
enum ScreenText {
    static let findYourServer = "Find your server"
    static let couldntConnect = "Couldn't connect"
    static let checkYourServer = "Check your server"
    static let foundIt = "Found it"
    static let useHTTPQuestion = "Use HTTP?"
    static let tryAgain = "Try Again"
    static let changeAddress = "Change Address"
    static let cancel = "Cancel"
    static let continueButton = "Continue"
    /// Shown when the system blocks a plain `http://` address.
    static let blockedHTTP = "This Apple TV won't use that address without encryption."
}
