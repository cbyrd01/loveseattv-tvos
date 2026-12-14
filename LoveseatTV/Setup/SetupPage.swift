import SwiftUI

/// The shared layout of the setup steps: a rounded bold title, one line of body text, and the
/// step's controls. It scrolls at the largest text sizes, and the text becomes focusable there
/// so the remote can scroll back up to it. The system's safe area is the only inset.
struct SetupPage<Controls: View>: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    @ViewBuilder let controls: Controls
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 24) {
                    Text(title)
                        .font(.title)
                        .fontDesign(.rounded)
                        .bold()
                        .foregroundStyle(Color(.textPrimary))
                    Text(detail)
                        .font(.body)
                        .foregroundStyle(Color(.textSecondary))
                }
                .padding(dynamicTypeSize.isAccessibilitySize ? 24 : 0)
                .contentShape(.hoverEffect, .rect(cornerRadius: 24))
                .accessibilityElement(children: .combine)
                .hoverEffect(.highlight, isEnabled: dynamicTypeSize.isAccessibilitySize)
                .focusable(dynamicTypeSize.isAccessibilitySize)
                controls
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(.ground))
    }
}
