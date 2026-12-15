public import LoveseatAPI
public import Observation
import os

/// Decides at launch whether this Apple TV is paired, and moves between setup and paired.
@MainActor @Observable
public final class AppSession {
    public enum Notice: Sendable, Equatable {
        case revoked
    }

    public enum State: Equatable, Sendable, CustomStringConvertible {
        case checking
        case setup(notice: Notice?, address: ServerAddress?)
        case paired(ServerCredentials, DeviceStatus)

        /// The case name alone, so no interpolation can print the address or device name.
        public var description: String { String(describing: name) }

        var name: StaticString {
            switch self {
            case .checking: "checking"
            case .setup: "setup"
            case .paired: "paired"
            }
        }
    }

    public private(set) var state: State = .checking

    private let store: any CredentialStore
    private let devices: any DeviceChecking
    private static let log = Logger(subsystem: "io.github.cbyrd01.LoveseatTV", category: "session")

    public init(store: any CredentialStore, devices: any DeviceChecking) {
        self.store = store
        self.devices = devices
    }

    /// Reads the Keychain. With a saved pairing it enters `.paired` at once, with the status `.checking`,
    /// then asks the server once; the screen never waits on the network. Only a revoked token
    /// leaves the paired state: an unreachable or unexpected answer keeps the pairing and is
    /// recorded in the status. An answer
    /// applies only while the session is still paired with the credentials it asked about.
    /// Does nothing unless the session is still checking.
    public func start() async {
        guard state == .checking else { return }
        let credentials: ServerCredentials
        do {
            guard let found = try store.load() else {
                set(.setup(notice: nil, address: nil))
                return
            }
            credentials = found
        } catch {
            Self.log.error("credential load failed: \(Self.status(of: error), privacy: .public)")
            set(.setup(notice: nil, address: nil))
            return
        }
        set(.paired(credentials, .checking))
        await checkDevice(credentials)
    }

    /// Asks the server about the paired token and records the answer, only while the session is
    /// still paired with these credentials.
    private func checkDevice(_ credentials: ServerCredentials) async {
        let check: DeviceCheck
        do {
            check = try await devices.current(base: credentials.address.url, token: credentials.token)
        } catch {
            // Cancelled (the view went away): the status stays `.checking` until the next launch.
            return
        }
        guard case .paired(let now, _) = state, now == credentials else { return }
        switch check {
        case .paired(let device): set(.paired(credentials, .known(device)))
        case .revoked: handleRevoked()
        case .unreachable: set(.paired(credentials, .unreachable))
        case .unexpected: set(.paired(credentials, .unexpected))
        }
    }

    /// Saves the credentials a pairing produced, then enters the paired state. Without a device
    /// from the pairing, asks the server once, as `start()` does.
    public func didPair(_ credentials: ServerCredentials, device: CurrentDevice?) async throws {
        try store.save(credentials)
        guard let device else {
            set(.paired(credentials, .checking))
            await checkDevice(credentials)
            return
        }
        set(.paired(credentials, .known(device)))
    }

    /// Deletes the Keychain item and returns to setup (even if the delete failed), then tells
    /// the server to forget this device, best effort. Leaving `.paired` first means a second
    /// call during the server round trip does nothing. Does nothing outside `.paired`.
    public func forget() async {
        guard case .paired(let credentials, _) = state else { return }
        deleteItem()
        set(.setup(notice: nil, address: nil))
        await devices.forget(base: credentials.address.url, token: credentials.token)
    }

    /// The server rejected the token mid-session: drop it, keep the address for setup.
    /// Does nothing unless paired.
    public func handleRevoked() {
        guard case .paired(let credentials, _) = state else { return }
        deleteItem()
        set(.setup(notice: .revoked, address: credentials.address))
    }

    private func deleteItem() {
        do {
            try store.delete()
        } catch {
            Self.log.error("credential delete failed: \(Self.status(of: error), privacy: .public)")
        }
    }

    /// The Keychain's `OSStatus`, or 0 for any other error. Safe to log.
    private static func status(of error: any Error) -> Int32 {
        (error as? KeychainError)?.status ?? 0
    }

    private func set(_ newState: State) {
        state = newState
        Self.log.info("session state: \(newState.name, privacy: .public)")
    }
}
