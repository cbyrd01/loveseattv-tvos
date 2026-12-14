import SwiftUI

/// Stands in for a tab until its plan builds it: a title and one line on what comes here.
struct PlaceholderView: View {
    let title: LocalizedStringResource
    let line: LocalizedStringResource

    var body: some View {
        VStack(spacing: 16) {
            Text(title).screenTitle()
            Text(line).secondaryBody()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.ground))
    }
}
