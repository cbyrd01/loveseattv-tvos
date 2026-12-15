public import LoveseatAPI
public import Observation
import os

/// Decides at launch whether this Apple TV is paired, and moves between setup and paired.
@MainActor @Observable
public final class AppSession {
    public enum Notice: Sendable, Equatable {
        case revoked
    }

    public enum State: Equatable, Sendable {
        case checking
        case setup(notice: Notice?, address: ServerAddress?)
        case paired(ServerCredentials, CurrentDevice?)

        /// The case name alone, safe to log.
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

    /// Reads the Keychain and asks the server once. Only a revoked token leaves the paired
    /// state: an unreachable or unexpected answer keeps the pairing. Does nothing unless the
    /// session is still checking.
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
            Self.log.error("credential load failed")
            set(.setup(notice: nil, address: nil))
            return
        }
        let check: DeviceCheck
        do {
            check = try await devices.current(base: credentials.address.url, token: credentials.token)
        } catch {
            // Cancelled (the view went away): stay as we are, and let the next start decide.
            return
        }
        guard state == .checking else { return }
        switch check {
        case .paired(let device): set(.paired(credentials, device))
        case .revoked:
            deleteItem()
            set(.setup(notice: .revoked, address: credentials.address))
        case .unreachable, .unexpected: set(.paired(credentials, nil))
        }
    }

    /// Saves the credentials a pairing produced, then enters the paired state.
    public func didPair(_ credentials: ServerCredentials, device: CurrentDevice?) throws {
        try store.save(credentials)
        set(.paired(credentials, device))
    }

    /// Tells the server to forget this device (best effort), deletes the Keychain item and
    /// returns to setup, even if the server was unreachable or the delete failed.
    public func forget() async {
        guard case .paired(let credentials, _) = state else { return }
        await devices.forget(base: credentials.address.url, token: credentials.token)
        deleteItem()
        set(.setup(notice: nil, address: nil))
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
            Self.log.error("credential delete failed")
        }
    }

    private func set(_ newState: State) {
        state = newState
        Self.log.info("session state: \(newState.name, privacy: .public)")
    }
}
