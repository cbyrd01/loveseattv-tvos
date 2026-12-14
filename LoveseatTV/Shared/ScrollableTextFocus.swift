import SwiftUI

extension View {
    /// At accessibility text sizes, makes read-only text one focusable element with the
    /// system highlight, so the remote can scroll to it. At other sizes it changes nothing.
    /// `hoverEffect` comes before `focusable`.
    func scrollableTextFocus() -> some View {
        modifier(ScrollableTextFocus())
    }

    /// A read-only element the remote can move onto, lifting on focus. Apply it to the text
    /// itself, before any frame, so the lift wraps the text only.
    func liftOnFocus() -> some View {
        hoverEffect(.lift).focusable()
    }
}

private struct ScrollableTextFocus: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .padding(dynamicTypeSize.isAccessibilitySize ? 24 : 0)
            .contentShape(.hoverEffect, .rect(cornerRadius: Metrics.cardRadius))
            .accessibilityElement(children: .combine)
            .hoverEffect(.highlight, isEnabled: dynamicTypeSize.isAccessibilitySize)
            .focusable(dynamicTypeSize.isAccessibilitySize)
    }
}
