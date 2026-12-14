import Foundation
import Testing

@testable import LoveseatAPI
@testable import LoveseatSetup

/// Returns scripted results per URL, records each call and can hold a check until released.
actor FakeChecker: HealthChecking {
    private var results: [URL: HealthCheckResult] = [:]
    private var held: Set<URL> = []
    private var waiting: [URL: [CheckedContinuation<Void, Never>]] = [:]
    private(set) var calls: [URL] = []

    func script(_ url: URL, _ result: HealthCheckResult, hold: Bool = false) {
        results[url] = result
        if hold { held.insert(url) }
    }

    func check(_ base: URL) async -> HealthCheckResult {
        calls.append(base)
        if held.contains(base) {
            await withCheckedContinuation { waiting[base, default: []].append($0) }
        }
        return results[base] ?? .unreachable(.other)
    }

    func release(_ url: URL) {
        held.remove(url)
        for continuation in waiting.removeValue(forKey: url) ?? [] { continuation.resume() }
    }

    /// Waits up to 5 s for `count` calls, and records an issue if they never come.
    func waitForCalls(_ count: Int) async {
        let deadline = ContinuousClock.now + .seconds(5)
        while calls.count < count, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(1))
        }
        if calls.count < count { Issue.record("Expected \(count) check calls, saw \(calls.count)") }
    }
}

@MainActor
struct SetupModelTests {
    let checker = FakeChecker()
    let model: SetupModel
    let health = Health(status: "ok", name: "loveseattv-server", version: "0.1.0")

    init() {
        model = SetupModel(checker: checker)
    }

    private func addresses(_ input: String) throws(AddressError) -> [ServerAddress] {
        try AddressParser.candidates(from: input)
    }

    @Test("Bad input fails without a check")
    func badInput() async {
        await model.submit("  ")
        #expect(model.state == .failed(.address(.empty)))
        #expect(await checker.calls.isEmpty)
    }

    @Test("HTTPS answering ready is found, and HTTP is never tried")
    func httpsReady() async throws {
        let both = try addresses("nas.local")
        await checker.script(both[0].url, .ready(health))
        await model.submit("nas.local")
        #expect(model.state == .found(both[0], health))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("Unreachable HTTPS offers HTTP, and accepting checks it")
    func offersInsecure() async throws {
        let both = try addresses("nas.local")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await checker.script(both[1].url, .ready(health))
        await model.submit("nas.local")
        #expect(model.state == .offerInsecure(both[1]))
        #expect(await checker.calls == [both[0].url])
        await model.acceptInsecure()
        #expect(model.state == .found(both[1], health))
    }

    @Test("HTTPS reaching the wrong server fails without trying HTTP")
    func httpsWrongServer() async throws {
        let both = try addresses("nas.local")
        await checker.script(both[0].url, .notLoveseatServer)
        await model.submit("nas.local")
        #expect(model.state == .failed(.check(both[0], .notLoveseatServer)))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("An explicit http:// address is checked directly, with no offer")
    func explicitHTTP() async throws {
        let only = try addresses("http://nas.local:8080")
        await checker.script(only[0].url, .unreachable(.cannotConnect))
        await model.submit("http://nas.local:8080")
        #expect(model.state == .failed(.check(only[0], .unreachable(.cannotConnect))))
    }

    @Test("An explicit https:// address that is unreachable fails with no offer")
    func explicitHTTPSUnreachable() async throws {
        let only = try addresses("https://nas.local")
        await checker.script(only[0].url, .unreachable(.timedOut))
        await model.submit("https://nas.local")
        #expect(model.state == .failed(.check(only[0], .unreachable(.timedOut))))
    }

    @Test("Unavailable and incompatible servers fail with that result")
    func unavailableAndIncompatible() async throws {
        let only = try addresses("https://nas.local")
        let results: [HealthCheckResult] = [.unavailable(health), .incompatible(health)]
        for result in results {
            await checker.script(only[0].url, result)
            await model.submit("https://nas.local")
            #expect(model.state == .failed(.check(only[0], result)))
        }
    }

    @Test("Editing during a check returns to entry, and the stale result is discarded")
    func editDuringCheck() async throws {
        let both = try addresses("nas.local")
        await checker.script(both[0].url, .unreachable(.other), hold: true)
        let first = Task { await model.submit("nas.local") }
        await checker.waitForCalls(1)
        #expect(model.state == .checking(both[0]))
        model.edit()
        #expect(model.state == .enteringAddress)
        await checker.release(both[0].url)
        await first.value
        #expect(model.state == .enteringAddress)
    }

    @Test("A cancelled check returns to entry instead of offering HTTP")
    func cancelledCheck() async throws {
        let both = try addresses("nas.local")
        await checker.script(both[0].url, .unreachable(.other), hold: true)
        let first = Task { await model.submit("nas.local") }
        await checker.waitForCalls(1)
        first.cancel()
        await checker.release(both[0].url)
        await first.value
        #expect(model.state == .enteringAddress)
    }

    @Test("A new submit during a check wins over the stale result")
    func supersededCheck() async throws {
        let old = try addresses("old.local")
        let new = try addresses("new.local")
        await checker.script(old[0].url, .unreachable(.other), hold: true)
        await checker.script(new[0].url, .ready(health))
        let first = Task { await model.submit("old.local") }
        await checker.waitForCalls(1)
        await model.submit("new.local")
        #expect(model.state == .found(new[0], health))
        await checker.release(old[0].url)
        await first.value
        #expect(model.state == .found(new[0], health))
    }

    @Test("acceptInsecure does nothing outside the offer")
    func acceptInsecureElsewhere() async {
        await model.acceptInsecure()
        #expect(model.state == .enteringAddress)
        #expect(await checker.calls.isEmpty)
    }

    @Test("edit returns to entry from a result")
    func editFromFound() async throws {
        let only = try addresses("https://nas.local")
        await checker.script(only[0].url, .ready(health))
        await model.submit("https://nas.local")
        model.edit()
        #expect(model.state == .enteringAddress)
    }
}
