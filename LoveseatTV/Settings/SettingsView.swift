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
    let health: Health?
    let paired: PairedServer?
    @State private var selection: Pane = .server
    @FocusState private var focusedPane: Pane?

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            // Drawn here, not with .navigationTitle, so it takes TextPrimary (the system's
            // title colour is under 3:1 on our grounds).
            Text("Settings")
                .screenTitle()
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
        case .server: ServerSettingsView(address: address, health: health, paired: paired)
        case .profile: ProfileSettingsView()
        case .about: AboutView()
        }
    }
}

/// Read-only rows, focusable so the remote can move into the pane.
private struct ServerSettingsView: View {
    let address: ServerAddress
    let health: Health?
    let paired: PairedServer?
    @State private var confirmingForget = false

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
            if let health {
                row {
                    LabeledContent("Version") {
                        Text(verbatim: SetupMessages.displayVersion(health.version)).lineLimit(1)
                    }
                }
            }
            if !address.isEncrypted {
                row { Text(SetupMessages.notEncrypted) }
            }
            if let paired {
                pairedRows(paired)
            }
        }
    }

    @ViewBuilder
    private func pairedRows(_ paired: PairedServer) -> some View {
        switch paired.device {
        case .known(let device):
            row {
                LabeledContent("Name") {
                    Text(verbatim: SetupMessages.displayName(device.name) ?? String(localized: "Unknown"))
                        .lineLimit(1)
                }
            }
            row {
                LabeledContent("Paired") {
                    Text(device.pairedAt, format: .dateTime.day().month().year())
                }
            }
        case .checking:
            row { Text("Checking your server…").secondaryBody() }
        case .unreachable:
            row { Text("Couldn't reach your server when the app opened.").secondaryBody() }
        case .unexpected:
            row {
                Text("Your server answered in a way this app doesn't understand.").secondaryBody()
            }
        }
        Button("Forget This Server", role: .destructive) { confirmingForget = true }
            .confirmationDialog(
                "Forget this server?", isPresented: $confirmingForget, titleVisibility: .visible
            ) {
                Button("Forget", role: .destructive) { Task { await paired.forget() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This Apple TV will stop using it. You can pair it again later.")
            }
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .frame(maxWidth: 900, alignment: .leading)
            .contentShape(.rect(cornerRadius: Metrics.cardRadius))
            .contentShape(.hoverEffect, .rect(cornerRadius: Metrics.cardRadius))
            .liftOnFocus()
    }
}

private struct ProfileSettingsView: View {
    var body: some View {
        Text("Profiles come with Together. Nothing to set here yet.")
            .secondaryBody()
            .liftOnFocus()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
