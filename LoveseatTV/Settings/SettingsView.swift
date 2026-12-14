import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// A list of sections with the chosen one beside it. The tab bar stays pinned above.
struct SettingsView: View {
    enum Pane: String, CaseIterable, Identifiable {
        case server, profile, about

        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .server: "Server"
            case .profile: "Profile"
            case .about: "About"
            }
        }
    }

    let address: ServerAddress
    let health: Health
    @State private var selection: Pane? = .server

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $selection) { pane in
                NavigationLink(value: pane) {
                    Text(pane.title)
                }
            }
            .navigationTitle("Settings")
        } detail: {
            switch selection ?? .server {
            case .server: ServerSettingsView(address: address, health: health)
            case .profile: ProfileSettingsView()
            case .about: AboutView()
            }
        }
    }
}

private struct ServerSettingsView: View {
    let address: ServerAddress
    let health: Health

    var body: some View {
        List {
            LabeledContent("Address") { Text(verbatim: address.url.absoluteString) }
            LabeledContent("Version") {
                Text(verbatim: SetupMessages.displayVersion(health.version)).lineLimit(1)
            }
            if !address.isEncrypted {
                Text(SetupMessages.notEncrypted)
            }
        }
        .navigationTitle("Server")
    }
}

private struct ProfileSettingsView: View {
    var body: some View {
        Text("Profiles come with Together. Nothing to set here yet.")
            .font(.body)
            .foregroundStyle(Color(.textSecondary))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Profile")
    }
}
