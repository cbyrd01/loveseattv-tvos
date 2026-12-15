import SwiftUI

/// Asks for the server's address, with what went wrong with the last one, if anything. A notice
/// (the server dropped this Apple TV) shows above the detail line while the address is being
/// entered.
struct AddressStepView: View {
    private enum Focus { case field, continueButton }

    @Binding var address: String
    let notice: LocalizedStringResource?
    let message: LocalizedStringResource?
    /// The field arrived filled in, so Continue is the likely next move and takes the focus.
    let prefilled: Bool
    let onContinue: () -> Void
    @FocusState private var focus: Focus?

    private static let fieldTitle: LocalizedStringResource = "Server address"
    private static let sampleAddress: LocalizedStringResource = "nas.local:8080"

    var body: some View {
        SetupPage(
            title: "Find your server",
            detail: "Enter the address of your LoveseatTV server, such as nas.local:8080.",
            notice: notice
        ) {
            field
            if let message {
                Text(message).secondaryBody()
            }
            Button("Continue", action: onContinue).focused($focus, equals: .continueButton)
        }
        .defaultFocus($focus, prefilled ? .continueButton : .field)
        .onAppear {
            // VoiceOver doesn't re-read the screen when it appears, so say the notice.
            if let notice { AccessibilityNotification.Announcement(String(localized: notice)).post() }
        }
    }

    private var field: some View {
        TextField(text: $address, prompt: Text(Self.sampleAddress)) { Text(Self.fieldTitle) }
            .textContentType(.URL)
            .keyboardType(.URL)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onSubmit(onContinue)
            .focused($focus, equals: .field)
            .accessibilityLabel(Text(Self.fieldTitle))
            .modifier(FieldHint(texts: [notice, message].compactMap { $0 }))
    }
}

/// Reads the notice and message as the field's hint, and adds no hint when there are none.
private struct FieldHint: ViewModifier {
    let texts: [LocalizedStringResource]

    func body(content: Content) -> some View {
        if texts.isEmpty {
            content
        } else {
            content.accessibilityHint(Text(texts.map { String(localized: $0) }.joined(separator: " ")))
        }
    }
}

/// The check in progress. Cancel and Menu both go back to the address.
struct CheckingView: View {
    let onCancel: () -> Void
    @FocusState private var cancelFocused: Bool

    var body: some View {
        SetupPage(title: "Checking", detail: "Looking for your server.") {
            ProgressView()
            Button("Cancel", action: onCancel).focused($cancelFocused)
        }
        .defaultFocus($cancelFocused, true)
    }
}
