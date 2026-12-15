import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// Routes on the session: the ground colour while it checks, setup when this Apple TV isn't
/// paired, the app when it is. Until pairing arrives, setup's "Found it" still opens the app.
struct RootView: View {
    /// Built once for the app's life: the transport owns a `URLSession` that is never invalidated.
    @State private var session: AppSession
    @State private var setup: SetupModel
    @State private var confirmed: ServerAddress?

    init() {
        let transport = URLSessionTransport()
        _session = State(
            initialValue: AppSession(
                store: KeychainCredentialStore(), devices: DeviceClient(transport: transport)))
        _setup = State(initialValue: SetupModel(checker: HealthChecker(transport: transport)))
    }

    var body: some View {
        Group {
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
    }

    @ViewBuilder
    private func unpaired(notice: AppSession.Notice?, address: ServerAddress?) -> some View {
        if case .found(let address, let health) = setup.state, confirmed == address {
            MainTabView(address: address, health: health, paired: nil)
        } else {
            SetupView(
                setup: setup, prefill: address?.url.absoluteString ?? "",
                notice: notice == .revoked ? SetupMessages.revoked : nil
            ) { confirmed = $0 }
        }
    }
}
