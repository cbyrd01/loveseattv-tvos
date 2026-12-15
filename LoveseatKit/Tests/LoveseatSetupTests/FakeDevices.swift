import Foundation
import Synchronization

@testable import LoveseatAPI
@testable import LoveseatSetup

/// Suspends callers until the test releases them.
final class Gate: Sendable {
    private let waiting = Mutex<[CheckedContinuation<Void, Never>]>([])

    /// Suspends the caller until `release()`.
    func hold() async {
        await withCheckedContinuation { continuation in
            waiting.withLock { $0.append(continuation) }
        }
    }

    /// Waits up to 5 s for a caller to be suspended in `hold()`.
    func waitUntilSuspended() async -> Bool {
        let deadline = ContinuousClock.now + .seconds(5)
        while waiting.withLock({ $0.isEmpty }), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(1))
        }
        return waiting.withLock { !$0.isEmpty }
    }

    func release() {
        let held = waiting.withLock { continuations in
            defer { continuations = [] }
            return continuations
        }
        for continuation in held { continuation.resume() }
    }
}

/// Returns a scripted answer, records its calls, can throw `CancellationError` and can hold
/// `current` or `forget` until the test releases them.
final class FakeDevices: DeviceChecking {
    private struct State {
        var checks = 0
        var forgets: [(base: URL, token: String)] = []
    }

    private let state = Mutex(State())
    private let answer: DeviceCheck?
    private let checkGate: Gate?
    private let forgetGate: Gate?

    /// `nil` makes `current` throw `CancellationError`. `hold` suspends `current` and
    /// `holdForget` suspends `forget`, each until `release()`.
    init(_ answer: DeviceCheck?, hold: Bool = false, holdForget: Bool = false) {
        self.answer = answer
        checkGate = hold ? Gate() : nil
        forgetGate = holdForget ? Gate() : nil
    }

    var checkCount: Int { state.withLock { $0.checks } }
    var forgetCount: Int { state.withLock { $0.forgets.count } }
    var forgetCalls: [(base: URL, token: String)] { state.withLock { $0.forgets } }

    func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck {
        state.withLock { $0.checks += 1 }
        await checkGate?.hold()
        guard let answer else { throw CancellationError() }
        return answer
    }

    func forget(base: URL, token: String) async {
        state.withLock { $0.forgets.append((base, token)) }
        await forgetGate?.hold()
    }

    func release() {
        checkGate?.release()
        forgetGate?.release()
    }

    func waitForCheck() async -> Bool { await checkGate?.waitUntilSuspended() ?? false }

    func waitForForget() async -> Bool { await forgetGate?.waitUntilSuspended() ?? false }
}
