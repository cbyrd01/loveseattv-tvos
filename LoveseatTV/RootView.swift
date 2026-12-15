import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// Routes on the session: the ground colour while it reads the Keychain, setup when this Apple TV
/// isn't paired, the app when it is. Until pairing arrives, setup's "Found it" still opens the app.
struct RootView: View {
    @State private var session: AppSession
    @State private var setup: SetupModel
    @State private var confirmed: ServerAddress?

    /// Built once for the app's life, because `LoveseatTVApp` has no state that could rebuild
    /// this view. The transport owns a `URLSession` that is never invalidated.
    init() {
        let transport = URLSessionTransport()
        _session = State(
            initialValue: AppSession(
                store: KeychainCredentialStore(), devices: DeviceClient(transport: transport)))
        _setup = State(initialValue: SetupModel(checker: HealthChecker(transport: transport)))
    }

    var body: some View {
        ZStack {
            switch session.state {
            case .checking:
                Color(.ground)
            case .setup(let notice, let address):
                unpaired(notice: notice, address: address)
            case .paired(let credentials, let device):
                MainTabView(
                    address: credentials.address, health: nil,
                    paired: PairedServer(device: device, forget: { await session.forget() }))
            }
        }
        .background(Color(.ground))
        .task { await session.start() }
        .onChange(of: session.state) { old, new in
            // Forget and revoke always land on a fresh setup, whatever the last one showed.
            if case .setup = new, case .setup = old { return }
            if case .setup = new {
                setup.edit()
                confirmed = nil
            }
        }
    }

    @ViewBuilder
    private func unpaired(notice: AppSession.Notice?, address: ServerAddress?) -> some View {
        if case .found(let address, let health) = setup.state, confirmed == address {
            MainTabView(address: address, health: health, paired: nil)
        } else {
            SetupView(
                setup: setup, prefill: SetupMessages.prefill(for: address),
                notice: notice.map(SetupMessages.text(for:))
            ) { confirmed = $0 }
        }
    }
}
