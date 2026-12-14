import LoveseatSetup
import SwiftUI

/// Shows the setup step for the model's state. Menu returns to the address step from every
/// other step; on the address step it leaves the app, as the system does by default.
struct SetupView: View {
    let setup: SetupModel
    let onConfirm: (ServerAddress) -> Void
    /// Kept here so the text survives a failed check and Try Again.
    @State private var typed = ""
    @State private var check: Task<Void, Never>?

    var body: some View {
        switch setup.state {
        case .enteringAddress:
            AddressStepView(address: $typed, message: nil, onContinue: submit)
        case .failed(.address(let error)):
            AddressStepView(
                address: $typed, message: SetupMessages.text(for: .address(error)),
                onContinue: submit)
        case .checking:
            CheckingView(onCancel: cancel)
                .onExitCommand(perform: cancel)
        case .offerInsecure(let offered):
            CheckResultView(
                result: .offerInsecure(offered),
                accept: { run { await setup.acceptInsecure(offered) } },
                edit: cancel, confirm: onConfirm
            )
            .onExitCommand(perform: cancel)
        case .found(let address, let health):
            CheckResultView(
                result: .found(address, health), accept: {}, edit: cancel, confirm: onConfirm
            )
            .onExitCommand(perform: cancel)
        case .failed(let failure):
            CheckResultView(
                result: .failed(failure), accept: {}, edit: cancel, confirm: onConfirm
            )
            .onExitCommand(perform: cancel)
        }
    }

    private func submit() {
        run { await setup.submit(typed) }
    }

    private func run(_ work: @escaping () async -> Void) {
        check?.cancel()
        check = Task { await work() }
    }

    private func cancel() {
        check?.cancel()
        setup.edit()
    }
}
