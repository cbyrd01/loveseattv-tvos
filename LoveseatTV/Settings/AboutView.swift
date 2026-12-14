import SwiftUI

/// The attribution TMDB and JustWatch ask for, in Body on Surface. TMDB's terms ask that its
/// logo be less prominent than the app's own mark, so the logo is a quarter of the mark's
/// height at every text size.
struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var scaledMarkHeight = 96.0

    private var markHeight: Double { min(scaledMarkHeight, 128) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                Image(.brandMark)
                    .resizable()
                    .scaledToFit()
                    .frame(height: markHeight)
                    .accessibilityHidden(true)
                tmdbLogo
                // At large sizes, focusable (with the system highlight) so the remote can scroll
                // to the last line.
                VStack(alignment: .leading, spacing: 24) {
                    Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                    Text("Streaming availability data is provided by JustWatch.")
                }
                .padding(dynamicTypeSize.isAccessibilitySize ? 24 : 0)
                .contentShape(.hoverEffect, .rect(cornerRadius: 24))
                .accessibilityElement(children: .combine)
                .hoverEffect(.highlight, isEnabled: dynamicTypeSize.isAccessibilitySize)
                .focusable(dynamicTypeSize.isAccessibilitySize)
            }
            .font(.body)
            .foregroundStyle(Color(.textPrimary))
            .padding(40)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.surface), in: .rect(cornerRadius: 24))
            .overlay {
                if colorScheme == .light {
                    RoundedRectangle(cornerRadius: 24).stroke(Color(.separator), lineWidth: 1)
                }
            }
        }
    }

    /// In light appearance TMDB's gradient logo is under 2:1 on white, so it sits on TMDB's
    /// primary dark blue.
    private var tmdbLogo: some View {
        Image(.tmdbLogo)
            .resizable()
            .scaledToFit()
            .frame(height: markHeight / 4)
            .padding(colorScheme == .light ? 16 : 0)
            .background {
                if colorScheme == .light {
                    RoundedRectangle(cornerRadius: 16).fill(Color(.tmdbPlate))
                }
            }
            .accessibilityLabel("The Movie Database (TMDB)")
    }
}
