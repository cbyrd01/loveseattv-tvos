import SwiftUI

/// The shared layout of the setup steps: a rounded bold title, one line of body text, and the
/// step's controls. Stacks and scrolls at the largest text sizes.
struct SetupPage<Controls: View>: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    @ViewBuilder let controls: Controls

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(title)
                    .font(.title)
                    .fontDesign(.rounded)
                    .bold()
                    .foregroundStyle(Color(.textPrimary))
                Text(detail)
                    .font(.body)
                    .foregroundStyle(Color(.textSecondary))
                controls
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 80)
            .padding(.vertical, 60)
        }
        .background(Color(.ground))
    }
}
