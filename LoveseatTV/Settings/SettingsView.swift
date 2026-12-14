import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// The panes in one list at the leading third, the chosen pane in the other two thirds, under
/// one "Settings" title. The tab bar stays pinned above. Focus on a row chooses its pane.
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
    @State private var selection: Pane = .server
    @FocusState private var focusedPane: Pane?

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            // Drawn here, not with .navigationTitle, so it takes TextPrimary (the system's
            // title colour is under 3:1 on our grounds).
            Text("Settings")
                .font(.title)
                .fontDesign(.rounded)
                .bold()
                .foregroundStyle(Color(.textPrimary))
                .accessibilityAddTraits(.isHeader)
            GeometryReader { proxy in
                HStack(alignment: .top, spacing: 40) {
                    sidebar
                        .frame(width: proxy.size.width / 3)
                        .focusSection()
                    detail
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .focusSection()
                }
            }
        }
        .onChange(of: focusedPane) { _, pane in
            if let pane { selection = pane }
        }
    }

    private var sidebar: some View {
        List(Pane.allCases) { pane in
            Button {
                selection = pane
            } label: {
                HStack {
                    Text(pane.title)
                    Spacer()
                    if selection == pane {
                        Image(systemName: "checkmark")
                    }
                }
            }
            .focused($focusedPane, equals: pane)
            .accessibilityAddTraits(selection == pane ? .isSelected : [])
        }
        .scrollClipDisabled()
        .defaultFocus($focusedPane, selection, priority: .userInitiated)
    }

    @ViewBuilder private var detail: some View {
        switch selection {
        case .server: ServerSettingsView(address: address, health: health)
        case .profile: ProfileSettingsView()
        case .about: AboutView()
        }
    }
}

/// Read-only rows, focusable so the remote can move into the pane.
private struct ServerSettingsView: View {
    let address: ServerAddress
    let health: Health

    var body: some View {
        ScrollView {
            rows
        }
        .scrollClipDisabled()
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: 16) {
            row {
                LabeledContent("Address") { Text(verbatim: address.url.absoluteString) }
            }
            row {
                LabeledContent("Version") {
                    Text(verbatim: SetupMessages.displayVersion(health.version)).lineLimit(1)
                }
            }
            if !address.isEncrypted {
                row { Text(SetupMessages.notEncrypted) }
            }
        }
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .frame(maxWidth: 900, alignment: .leading)
            .contentShape(.rect(cornerRadius: 24))
            .contentShape(.hoverEffect, .rect(cornerRadius: 24))
            .hoverEffect(.lift)
            .focusable()
    }
}

private struct ProfileSettingsView: View {
    var body: some View {
        Text("Profiles come with Together. Nothing to set here yet.")
            .font(.body)
            .foregroundStyle(Color(.textSecondary))
            .hoverEffect(.lift)
            .focusable()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
