public import Foundation
public import LoveseatAPI

/// Asks the server about this Apple TV's token. The session depends on this, so tests can
/// script it.
public protocol DeviceChecking: Sendable {
    func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck
    func forget(base: URL, token: String) async
}

extension DeviceClient: DeviceChecking {}
