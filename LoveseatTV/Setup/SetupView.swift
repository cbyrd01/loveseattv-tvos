import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// One request to the model. A new `id` restarts `.task(id:)`. Try Again re-checks the
/// failed address through `SetupModel.retry()`.
struct SetupRequest: Equatable {
    enum Action: Equatable {
        case submit(String)
        case acceptInsecure(ServerAddress)
        case retry
    }

    let id = UUID()
    let action: Action
}

/// Shows the setup step for the model's state. Menu returns to the address step from every
/// other step; on the address step it leaves the app, as the system does by default.
struct SetupView: View {
    let setup: SetupModel
    let onConfirm: (ServerAddress) -> Void
    /// Kept here so the text survives a failed check and Try Again.
    @State private var typed: String
    @State private var pending: SetupRequest?
    /// Shown until the first Continue, then gone.
    @State private var notice: LocalizedStringResource?
    private let prefilled: Bool

    /// `prefill` starts the address field, for a server this Apple TV was paired with.
    init(
        setup: SetupModel, prefill: String = "", notice: LocalizedStringResource? = nil,
        onConfirm: @escaping (ServerAddress) -> Void
    ) {
        self.setup = setup
        self.onConfirm = onConfirm
        prefilled = !prefill.isEmpty
        _typed = State(initialValue: prefill)
        _notice = State(initialValue: notice)
    }

    var body: some View {
        content
            .task(id: pending?.id) { await run(pending?.action) }
            .onChange(of: setup.state) { _, state in announce(state) }
    }

    @ViewBuilder private var content: some View {
        switch setup.state {
        case .enteringAddress:
            AddressStepView(
                address: $typed, notice: notice, message: nil, prefilled: prefilled,
                onContinue: submit)
        case .failed(.address(let error)):
            AddressStepView(
                address: $typed, notice: nil, message: SetupMessages.text(for: .address(error)),
                prefilled: prefilled, onContinue: submit)
        case .checking:
            CheckingView(onCancel: cancel)
                .onExitCommand(perform: cancel)
        case .offerInsecure(let offered):
            result(.offerInsecure(offered)) {
                pending = SetupRequest(action: .acceptInsecure(offered))
            }
        case .found(let address, let health):
            result(.found(address, health))
        case .failed(let failure):
            result(.failed(failure))
        }
    }

    private func result(_ result: CheckResultView.Result, accept: @escaping () -> Void = {})
        -> some View
    {
        CheckResultView(
            result: result, accept: accept, retry: { pending = SetupRequest(action: .retry) }, edit: cancel,
            confirm: onConfirm
        )
        .onExitCommand(perform: cancel)
    }

    private func run(_ action: SetupRequest.Action?) async {
        switch action {
        case .submit(let text): await setup.submit(text)
        case .acceptInsecure(let address): await setup.acceptInsecure(address)
        case .retry: await setup.retry()
        case nil: break
        }
    }

    private func submit() {
        notice = nil
        pending = SetupRequest(action: .submit(typed))
    }

    private func cancel() {
        pending = nil
        setup.edit()
    }

    /// VoiceOver doesn't re-read the screen when it changes under it, so say what happened.
    private func announce(_ state: SetupModel.State) {
        let message: LocalizedStringResource
        switch state {
        case .failed(let failure): message = SetupMessages.text(for: failure)
        case .found(_, let health): message = SetupMessages.found(version: health.version)
        case .offerInsecure: message = SetupMessages.offerInsecure
        case .enteringAddress, .checking: return
        }
        AccessibilityNotification.Announcement(String(localized: message)).post()
    }
}
