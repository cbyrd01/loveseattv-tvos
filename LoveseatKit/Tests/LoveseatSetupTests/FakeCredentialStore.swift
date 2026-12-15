import Foundation
import Synchronization

@testable import LoveseatAPI
@testable import LoveseatSetup

struct StoreFailure: Error {}

/// An in-memory store that records calls and can be told to fail.
final class FakeCredentialStore: CredentialStore {
    struct Failures: OptionSet, Sendable {
        let rawValue: Int
        static let load = Failures(rawValue: 1)
        static let save = Failures(rawValue: 2)
        static let delete = Failures(rawValue: 4)
    }

    private struct State {
        var stored: ServerCredentials?
        var deletes = 0
    }

    private let state: Mutex<State>
    private let failures: Failures

    init(_ credentials: ServerCredentials? = nil, failing failures: Failures = []) {
        state = Mutex(State(stored: credentials))
        self.failures = failures
    }

    var current: ServerCredentials? { state.withLock { $0.stored } }
    var deleteCount: Int { state.withLock { $0.deletes } }

    func load() throws -> ServerCredentials? {
        if failures.contains(.load) { throw StoreFailure() }
        return state.withLock { $0.stored }
    }

    func save(_ credentials: ServerCredentials) throws {
        if failures.contains(.save) { throw StoreFailure() }
        state.withLock { $0.stored = credentials }
    }

    func delete() throws {
        state.withLock { $0.deletes += 1 }
        if failures.contains(.delete) { throw StoreFailure() }
        state.withLock { $0.stored = nil }
    }
}
