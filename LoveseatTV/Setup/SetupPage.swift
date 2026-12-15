import SwiftUI

/// The shared layout of the setup steps: a rounded bold title, one line of body text, and the
/// step's controls. It scrolls at the largest text sizes, and the text becomes focusable there
/// so the remote can scroll back up to it. The system's safe area is the only inset.
struct SetupPage<Controls: View>: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    /// Something that happened before this step, above the detail line.
    var notice: LocalizedStringResource?
    @ViewBuilder let controls: Controls

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 24) {
                    Text(title).screenTitle()
                    if let notice {
                        Text(notice).primaryBody()
                    }
                    Text(detail).secondaryBody()
                }
                .scrollableTextFocus()
                controls
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(.ground))
    }
}
