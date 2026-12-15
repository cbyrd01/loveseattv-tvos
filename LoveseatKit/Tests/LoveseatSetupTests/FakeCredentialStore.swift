import Foundation

@testable import LoveseatAPI
@testable import LoveseatSetup

struct StoreFailure: Error {}

/// An in-memory store that records calls and can be told to fail.
final class FakeCredentialStore: CredentialStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: ServerCredentials?
    private var failLoad = false
    private var failDelete = false
    private var failSave = false
    private var deletes = 0

    init(_ credentials: ServerCredentials? = nil, failLoad: Bool = false, failDelete: Bool = false) {
        stored = credentials
        self.failLoad = failLoad
        self.failDelete = failDelete
    }

    var current: ServerCredentials? { lock.withLock { stored } }
    var deleteCount: Int { lock.withLock { deletes } }

    func failSaves() { lock.withLock { failSave = true } }

    func load() throws -> ServerCredentials? {
        try lock.withLock {
            if failLoad { throw StoreFailure() }
            return stored
        }
    }

    func save(_ credentials: ServerCredentials) throws {
        try lock.withLock {
            if failSave { throw StoreFailure() }
            stored = credentials
        }
    }

    func delete() throws {
        try lock.withLock {
            deletes += 1
            if failDelete { throw StoreFailure() }
            stored = nil
        }
    }
}

/// Returns a scripted answer, records forgets and can throw `CancellationError`.
final class FakeDevices: DeviceChecking, @unchecked Sendable {
    private let lock = NSLock()
    private let answer: DeviceCheck?
    private var forgotten = 0

    /// `nil` makes `current` throw `CancellationError`.
    init(_ answer: DeviceCheck?) { self.answer = answer }

    var forgetCount: Int { lock.withLock { forgotten } }

    func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck {
        guard let answer else { throw CancellationError() }
        return answer
    }

    func forget(base: URL, token: String) async {
        lock.withLock { forgotten += 1 }
    }
}
