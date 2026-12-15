import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// Setup, and the app it opens on "Found it" until pairing arrives. It owns the setup model and
/// the confirmed address, and `RootView` builds it only in the `.setup` route, so leaving setup
/// destroys them and entering it starts fresh.
struct SetupFlow: View {
    /// The server this Apple TV was paired with, if the server dropped it.
    let address: ServerAddress?
    let notice: AppSession.Notice?
    @State private var setup: SetupModel
    @State private var confirmed: ServerAddress?

    init(checker: HealthChecker, address: ServerAddress?, notice: AppSession.Notice?) {
        self.address = address
        self.notice = notice
        _setup = State(initialValue: SetupModel(checker: checker))
    }

    var body: some View {
        if case .found(let found, let health) = setup.state, confirmed == found {
            MainTabView(address: found, health: health, paired: nil)
        } else {
            SetupView(setup: setup, address: address, notice: notice) { confirmed = $0 }
        }
    }
}
