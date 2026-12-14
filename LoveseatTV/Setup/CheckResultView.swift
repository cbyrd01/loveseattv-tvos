import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// What the check found, or why it didn't, with the next step. The primary control takes
/// the initial focus, so the text above it never does.
struct CheckResultView: View {
    enum Result {
        case offerInsecure(ServerAddress)
        case found(ServerAddress, Health)
        case failed(SetupFailure)
    }

    let result: Result
    let accept: () -> Void
    /// Re-checks the address that failed.
    let retry: () -> Void
    let edit: () -> Void
    let confirm: (ServerAddress) -> Void
    @FocusState private var focused: Bool
    @FocusState private var failureFocus: FailureFocus?

    private enum FailureFocus {
        case tryAgain, changeAddress
    }

    var body: some View {
        switch result {
        case .offerInsecure:
            SetupPage(title: "Use HTTP?", detail: SetupMessages.offerInsecure) {
                Button("Change Address", action: edit).focused($focused)
                Button("Use HTTP", action: accept)
            }
            .defaultFocus($focused, true)
        case .found(let address, let health):
            SetupPage(title: "Found it", detail: SetupMessages.found(version: health.version)) {
                if !address.isEncrypted {
                    Text(SetupMessages.notEncrypted).secondaryBody()
                }
                Button("Continue") { confirm(address) }.focused($focused)
            }
            .defaultFocus($focused, true)
        case .failed(let failure):
            SetupPage(
                title: SetupMessages.title(for: failure), detail: SetupMessages.text(for: failure)
            ) {
                Button("Try Again", action: retry).focused($failureFocus, equals: .tryAgain)
                if SetupMessages.offersChangeAddress(for: failure) {
                    Button("Change Address", action: edit)
                        .focused($failureFocus, equals: .changeAddress)
                }
            }
            .defaultFocus(
                $failureFocus,
                SetupMessages.prefersChangeAddress(for: failure) ? .changeAddress : .tryAgain)
        }
    }
}
