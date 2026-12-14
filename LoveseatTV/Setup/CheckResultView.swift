import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// What the check found, or why it didn't, with the next step.
struct CheckResultView: View {
    enum Result {
        case offerInsecure(ServerAddress)
        case found(ServerAddress, Health)
        case failed(SetupFailure)
    }

    let result: Result
    let accept: () -> Void
    let edit: () -> Void
    let confirm: (ServerAddress) -> Void
    @FocusState private var focused: Bool

    var body: some View {
        switch result {
        case .offerInsecure:
            SetupPage(title: "Use HTTP?", detail: SetupMessages.offerInsecure) {
                Button("Change Address", action: edit).focused($focused)
                Button("Use HTTP", action: accept)
            }
            .defaultFocus($focused, true)
        case .found(let address, let health):
            SetupPage(title: "Found It", detail: SetupMessages.found(version: health.version)) {
                if !address.isEncrypted {
                    Text(SetupMessages.notEncrypted)
                        .font(.body)
                        .foregroundStyle(Color(.textSecondary))
                }
                Button("Continue") { confirm(address) }
            }
        case .failed(let failure):
            SetupPage(title: "Couldn't Connect", detail: SetupMessages.text(for: failure)) {
                Button("Try Again", action: edit)
            }
        }
    }
}
