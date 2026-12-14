import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// Setup until the person confirms the server it found, then the app. Nothing persists between
/// launches yet.
struct RootView: View {
    /// Built once for the app's life: the transport owns a `URLSession` that is never invalidated.
    @State private var setup = SetupModel(checker: HealthChecker(transport: URLSessionTransport()))
    @State private var confirmed: ServerAddress?

    var body: some View {
        Group {
            if case .found(let address, let health) = setup.state, confirmed == address {
                MainTabView(address: address, health: health)
            } else {
                SetupView(setup: setup) { confirmed = $0 }
            }
        }
        .background(Color(.ground))
    }
}
