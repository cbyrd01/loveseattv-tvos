import LoveseatAPI
import LoveseatSetup
import SwiftUI

/// The top bar: five tabs, search, and Settings at the trailing end beside search.
struct MainTabView: View {
    let address: ServerAddress
    /// Nil until the server has been checked in this launch.
    let health: Health?
    let paired: PairedServer?

    var body: some View {
        TabView {
            Tab("Tonight", systemImage: "moon.stars.fill") {
                PlaceholderView(
                    title: "Tonight", line: "Your next episodes and what's on tonight go here.")
            }
            Tab("Live", systemImage: "dot.radiowaves.left.and.right") {
                PlaceholderView(title: "Live", line: "What's on now across your channels goes here.")
            }
            Tab("Movies", systemImage: "film.fill") {
                PlaceholderView(title: "Movies", line: "Movies to browse and pick up again go here.")
            }
            Tab("Shows", systemImage: "tv.fill") {
                PlaceholderView(title: "Shows", line: "Shows to browse and pick up again go here.")
            }
            Tab("Room", systemImage: "lightbulb.fill") {
                PlaceholderView(title: "Room", line: "Lights and scenes for the room go here.")
            }
            Tab(role: .search) {
                PlaceholderView(title: "Search", line: "Search for movies and shows goes here.")
            }
            Tab {
                SettingsView(address: address, health: health, paired: paired)
            } label: {
                Label("Settings", systemImage: "gearshape.fill")
                    .labelStyle(.iconOnly)
            }
        }
    }
}
