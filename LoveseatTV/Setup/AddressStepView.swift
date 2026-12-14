import SwiftUI

/// Asks for the server's address, with what went wrong with the last one, if anything.
struct AddressStepView: View {
    @Binding var address: String
    let message: LocalizedStringResource?
    let onContinue: () -> Void

    var body: some View {
        SetupPage(
            title: "Find your server",
            detail: "Enter the address of your LoveseatTV server, such as nas.local:8080."
        ) {
            TextField("Server address", text: $address, prompt: Text("nas.local:8080"))
                .textContentType(.URL)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit(onContinue)
                .accessibilityHint(message.map { Text($0) } ?? Text(verbatim: ""))
            if let message {
                Text(message)
                    .font(.body)
                    .foregroundStyle(Color(.textSecondary))
            }
            Button("Continue", action: onContinue)
        }
    }
}

/// The check in progress. Cancel and Menu both go back to the address.
struct CheckingView: View {
    let onCancel: () -> Void

    var body: some View {
        SetupPage(title: "Checking", detail: "Looking for your server.") {
            ProgressView()
            Button("Cancel", action: onCancel)
        }
    }
}
