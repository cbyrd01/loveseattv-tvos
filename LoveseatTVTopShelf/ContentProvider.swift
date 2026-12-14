@preconcurrency import TVServices

/// Offers no Top Shelf content yet; Continue Watching and Up Next come later.
/// The system calls it off the main actor, so the class opts out of the target's default.
nonisolated final class ContentProvider: TVTopShelfContentProvider {
    override func loadTopShelfContent() async -> (any TVTopShelfContent)? {
        nil
    }
}
