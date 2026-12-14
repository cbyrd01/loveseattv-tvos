import SwiftUI

/// Stands in for a tab until its plan builds it: a title and one line on what comes here.
struct PlaceholderView: View {
    let title: LocalizedStringResource
    let line: LocalizedStringResource

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.title)
                .fontDesign(.rounded)
                .bold()
                .foregroundStyle(Color(.textPrimary))
            Text(line)
                .font(.body)
                .foregroundStyle(Color(.textSecondary))
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.ground))
    }
}
