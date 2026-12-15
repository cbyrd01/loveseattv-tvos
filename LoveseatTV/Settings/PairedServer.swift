import LoveseatAPI

/// What Settings shows about the server this Apple TV is paired with, and how to leave it.
struct PairedServer {
    /// Nil when the server couldn't be asked this launch.
    let device: CurrentDevice?
    let forget: @MainActor () async -> Void
}
