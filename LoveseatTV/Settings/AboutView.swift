import SwiftUI

/// The attribution TMDB and JustWatch ask for, in Body on Surface.
struct AboutView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric private var markHeight = 96.0
    @ScaledMetric private var logoHeight = 48.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                Image(.brandMark)
                    .resizable()
                    .scaledToFit()
                    .frame(height: markHeight)
                    .accessibilityHidden(true)
                Image(.tmdbLogo)
                    .resizable()
                    .scaledToFit()
                    .frame(height: logoHeight)
                    .accessibilityLabel("The Movie Database (TMDB)")
                Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                Text("Streaming availability data is provided by JustWatch.")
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
            .padding(40)
        }
        .navigationTitle("About")
    }
}
