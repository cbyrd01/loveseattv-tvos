import SwiftUI

/// The attribution TMDB and JustWatch ask for, in Body on Surface.
struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var markHeight = 96.0
    @ScaledMetric private var logoHeight = 48.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                // The mark is decoration; at the largest sizes the room goes to the text.
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(.brandMark)
                        .resizable()
                        .scaledToFit()
                        .frame(height: markHeight)
                        .accessibilityHidden(true)
                }
                tmdbLogo
                // Focusable so the remote can scroll down to the last line at large sizes.
                VStack(alignment: .leading, spacing: 24) {
                    Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                    Text("Streaming availability data is provided by JustWatch.")
                }
                .focusable()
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
        .navigationTitle("About")
    }

    /// In light appearance TMDB's gradient logo is under 2:1 on white, so it sits on TMDB's
    /// primary dark blue.
    private var tmdbLogo: some View {
        Image(.tmdbLogo)
            .resizable()
            .scaledToFit()
            .frame(height: logoHeight)
            .padding(colorScheme == .light ? 20 : 0)
            .background {
                if colorScheme == .light {
                    RoundedRectangle(cornerRadius: 16).fill(Color(.tmdbPlate))
                }
            }
            .accessibilityLabel("The Movie Database (TMDB)")
    }
}
