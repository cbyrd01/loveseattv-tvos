import LoveseatSetup

/// What Settings shows about the server this Apple TV is paired with, and how to leave it.
struct PairedServer {
    /// What this launch's check of the server found so far.
    let device: DeviceStatus
    let forget: @MainActor () async -> Void
}
