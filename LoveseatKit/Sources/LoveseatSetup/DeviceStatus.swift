public import LoveseatAPI

/// What the app knows about this Apple TV's device on the paired server.
public enum DeviceStatus: Equatable, Sendable {
    /// The server hasn't answered yet.
    case checking
    case known(CurrentDevice)
    case unreachable
    /// The server answered in a way this app doesn't understand.
    case unexpected
}
