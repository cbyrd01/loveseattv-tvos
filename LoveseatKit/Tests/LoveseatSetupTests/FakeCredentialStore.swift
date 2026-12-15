import Foundation

@testable import LoveseatAPI
@testable import LoveseatSetup

struct StoreFailure: Error {}

/// An in-memory store that records calls and can be told to fail.
final class FakeCredentialStore: CredentialStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: ServerCredentials?
    private let failLoad: Bool
    private let failDelete: Bool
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

/// Returns a scripted answer, records its calls, can throw `CancellationError` and can hold
/// `current` until the test releases it.
final class FakeDevices: DeviceChecking, @unchecked Sendable {
    private let lock = NSLock()
    private let answer: DeviceCheck?
    private let hold: Bool
    private let holdForget: Bool
    private var forgetWaiting: [CheckedContinuation<Void, Never>] = []
    private var forgets: [(base: URL, token: String)] = []
    private var checks = 0
    private var waiting: [CheckedContinuation<Void, Never>] = []

    /// `nil` makes `current` throw `CancellationError`. `hold` suspends `current` until `release()`.
    init(_ answer: DeviceCheck?, hold: Bool = false, holdForget: Bool = false) {
        self.answer = answer
        self.hold = hold
        self.holdForget = holdForget
    }

    var forgetCount: Int { lock.withLock { forgets.count } }
    var forgetCalls: [(base: URL, token: String)] { lock.withLock { forgets } }
    var checkCount: Int { lock.withLock { checks } }

    func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck {
        lock.withLock { checks += 1 }
        if hold {
            await withCheckedContinuation { continuation in
                lock.withLock { waiting.append(continuation) }
            }
        }
        guard let answer else { throw CancellationError() }
        return answer
    }

    func forget(base: URL, token: String) async {
        lock.withLock { forgets.append((base, token)) }
        if holdForget {
            await withCheckedContinuation { continuation in
                lock.withLock { forgetWaiting.append(continuation) }
            }
        }
    }

    func release() {
        let continuations = lock.withLock {
            let held = waiting + forgetWaiting
            waiting = []
            forgetWaiting = []
            return held
        }
        for continuation in continuations { continuation.resume() }
    }

    /// Waits up to 5 s for a held `current` call to be suspended.
    func waitForCheck() async -> Bool {
        let deadline = ContinuousClock.now + .seconds(5)
        while lock.withLock({ waiting.isEmpty }), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(1))
        }
        return lock.withLock { !waiting.isEmpty }
    }

    /// Waits up to 5 s for a held `forget` call to be suspended.
    func waitForForget() async -> Bool {
        let deadline = ContinuousClock.now + .seconds(5)
        while lock.withLock({ forgetWaiting.isEmpty }), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(1))
        }
        return lock.withLock { !forgetWaiting.isEmpty }
    }
}
