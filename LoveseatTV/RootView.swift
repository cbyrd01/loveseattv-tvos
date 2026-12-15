import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// Routes on the session: the ground colour while it reads the Keychain, setup when this Apple TV
/// isn't paired, the app when it is. Until pairing arrives, setup's "Found it" still opens the app.
struct RootView: View {
    @State private var session: AppSession
    private let checker: HealthChecker

    /// Built once for the app's life, because `LoveseatTVApp` has no state that could rebuild
    /// this view. The transport owns a `URLSession` that is never invalidated.
    init() {
        let transport = URLSessionTransport()
        _session = State(
            initialValue: AppSession(
                store: KeychainCredentialStore(), devices: DeviceClient(transport: transport)))
        checker = HealthChecker(transport: transport)
    }

    var body: some View {
        ZStack {
            switch session.state {
            case .checking:
                EmptyView()
            case .setup(let notice, let address):
                SetupFlow(checker: checker, address: address, notice: notice)
            case .paired(let credentials, let device):
                paired(credentials, device)
            }
        }
        .background(Color(.ground))
        .task { await session.start() }
    }

    private func paired(_ credentials: ServerCredentials, _ device: DeviceStatus) -> some View {
        let session = session
        return MainTabView(
            address: credentials.address, health: nil,
            paired: PairedServer(device: device, forget: { await session.forget() }))
    }
}
