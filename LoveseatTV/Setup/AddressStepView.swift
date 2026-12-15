import SwiftUI

/// Asks for the server's address, with what went wrong with the last one, if anything.
struct AddressStepView: View {
    @Binding var address: String
    let notice: LocalizedStringResource?
    let message: LocalizedStringResource?
    let onContinue: () -> Void
    @FocusState private var fieldFocused: Bool

    private static let fieldTitle: LocalizedStringResource = "Server address"
    private static let sampleAddress: LocalizedStringResource = "nas.local:8080"

    var body: some View {
        SetupPage(
            title: "Find your server",
            detail: "Enter the address of your LoveseatTV server, such as nas.local:8080."
        ) {
            if let notice {
                Text(notice).secondaryBody()
            }
            field
            if let message {
                Text(message).secondaryBody()
            }
            Button("Continue", action: onContinue)
        }
        .defaultFocus($fieldFocused, true)
    }

    private var field: some View {
        TextField(text: $address, prompt: Text(Self.sampleAddress)) { Text(Self.fieldTitle) }
            .textContentType(.URL)
            .keyboardType(.URL)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onSubmit(onContinue)
            .focused($fieldFocused)
            .accessibilityLabel(Text(Self.fieldTitle))
            .modifier(MessageHint(message: message))
    }
}

/// Reads the message as the field's hint, and adds no hint when there is none.
private struct MessageHint: ViewModifier {
    let message: LocalizedStringResource?

    func body(content: Content) -> some View {
        if let message {
            content.accessibilityHint(Text(message))
        } else {
            content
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
