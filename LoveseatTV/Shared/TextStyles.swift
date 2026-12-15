import SwiftUI

extension Text {
    /// The title of a screen: Title in the rounded design, bold, in `TextPrimary`.
    func screenTitle() -> Text {
        font(.title).fontDesign(.rounded).bold().foregroundStyle(Color(.textPrimary))
    }

    /// Body text that must be read first: Body in `TextPrimary`.
    func primaryBody() -> Text {
        font(.body).foregroundStyle(Color(.textPrimary))
    }

    /// Body text that supports the title: Body in `TextSecondary`.
    func secondaryBody() -> Text {
        font(.body).foregroundStyle(Color(.textSecondary))
    }
}
