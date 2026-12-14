@preconcurrency import TVServices

/// Offers no Top Shelf content yet; Continue Watching and Up Next come later.
/// The system calls it off the main actor, so the class opts out of the target's default.
/// `@preconcurrency import` is there because TVServices does not yet mark `TVTopShelfContent`
/// as `Sendable`, which strict concurrency needs for the return value. Drop it once TVServices
/// is Sendable-annotated.
nonisolated final class ContentProvider: TVTopShelfContentProvider {
    override func loadTopShelfContent() async -> (any TVTopShelfContent)? {
        nil
    }
}
