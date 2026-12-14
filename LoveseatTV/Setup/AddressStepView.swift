import SwiftUI

/// Asks for the server's address, with what went wrong with the last one, if anything.
struct AddressStepView: View {
    @Binding var address: String
    let message: LocalizedStringResource?
    let onContinue: () -> Void
    @FocusState private var fieldFocused: Bool

    var body: some View {
        SetupPage(
            title: "Find your server",
            detail: "Enter the address of your LoveseatTV server, such as nas.local:8080."
        ) {
            field
            if let message {
                Text(message)
                    .font(.body)
                    .foregroundStyle(Color(.textSecondary))
            }
            Button("Continue", action: onContinue)
        }
        .defaultFocus($fieldFocused, true)
    }

    @ViewBuilder private var field: some View {
        let field = TextField("Server address", text: $address, prompt: Text("nas.local:8080"))
            .textContentType(.URL)
            .keyboardType(.URL)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onSubmit(onContinue)
            .focused($fieldFocused)
            .accessibilityLabel(Text("Server address"))
        if let message {
            field.accessibilityHint(Text(message))
        } else {
            field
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
