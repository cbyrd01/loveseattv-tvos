import Foundation
import Testing

@testable import LoveseatAPI
@testable import LoveseatSetup

/// Returns scripted results per URL, records each call and can hold a check until released.
actor FakeChecker: HealthChecking {
    private var results: [URL: HealthCheckResult] = [:]
    private var held: Set<URL> = []
    private var cancelling: Set<URL> = []
    private var waiting: [URL: [CheckedContinuation<Void, Never>]] = [:]
    private(set) var calls: [URL] = []

    /// `cancels` makes the check throw `CancellationError` instead of returning `result`.
    func script(_ url: URL, _ result: HealthCheckResult, hold: Bool = false, cancels: Bool = false) {
        results[url] = result
        if hold { held.insert(url) }
        if cancels { cancelling.insert(url) }
    }

    func check(_ base: URL) async throws(CancellationError) -> HealthCheckResult {
        calls.append(base)
        if held.contains(base) {
            await withCheckedContinuation { waiting[base, default: []].append($0) }
        }
        if cancelling.contains(base) { throw CancellationError() }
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
    nonisolated static let health = Health(status: "ok", name: "loveseattv-server", version: "0.1.0")
    var health: Health { Self.health }

    init() {
        model = SetupModel(checker: checker)
    }

    @Test("Bad input fails without a check")
    func badInput() async {
        await model.submit("  ")
        #expect(model.state == .failed(.address(.empty)))
        #expect(await checker.calls.isEmpty)
    }

    @Test("HTTPS answering ready is found, and HTTP is never tried")
    func httpsReady() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .ready(health))
        await model.submit("nas.local")
        #expect(model.state == .found(both[0], health))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("Unreachable HTTPS offers HTTP, and accepting checks it")
    func offersInsecure() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await checker.script(both[1].url, .ready(health))
        await model.submit("nas.local")
        #expect(model.state == .offerInsecure(both[1]))
        #expect(await checker.calls == [both[0].url])
        await model.acceptInsecure(both[1])
        #expect(model.state == .found(both[1], health))
    }

    @Test(
        "Only a connection failure offers HTTP",
        arguments: [Unreachable.cannotConnect, .timedOut, .secureConnectionFailed])
    func connectionFailuresOfferHTTP(reason: Unreachable) async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(reason))
        await model.submit("nas.local")
        #expect(model.state == .offerInsecure(both[1]))
    }

    @Test(
        "Other failures go to the failure screen without offering HTTP",
        arguments: [Unreachable.other, .gatewayError, .insecureConnectionBlocked])
    func otherFailuresDoNotOfferHTTP(reason: Unreachable) async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(reason))
        await model.submit("nas.local")
        #expect(model.state == .failed(.check(both[0], .unreachable(reason))))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("A host DNS can't find makes no HTTP offer and the checker runs once")
    func hostNotFoundDoesNotOfferHTTP() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(.hostNotFound))
        await model.submit("nas.local")
        #expect(model.state == .failed(.check(both[0], .unreachable(.hostNotFound))))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("A .ts.net host never gets an HTTP offer, because ATS blocks it")
    func tailscaleHostDoesNotOfferHTTP() async throws {
        let both = try AddressParser.candidates(from: "box.tail1234.ts.net")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await model.submit("box.tail1234.ts.net")
        #expect(model.state == .failed(.check(both[0], .unreachable(.cannotConnect))))
    }

    @Test("A host that only resembles .ts.net still gets the offer")
    func lookalikeHostOffersHTTP() async throws {
        let both = try AddressParser.candidates(from: "warts.net")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await model.submit("warts.net")
        #expect(model.state == .offerInsecure(both[1]))
    }

    @Test("HTTPS reaching the wrong server fails without trying HTTP")
    func httpsWrongServer() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .notLoveseatServer)
        await model.submit("nas.local")
        #expect(model.state == .failed(.check(both[0], .notLoveseatServer)))
        #expect(await checker.calls == [both[0].url])
    }

    @Test(
        "An explicit scheme is checked directly, and failing it offers nothing",
        arguments: [
            ("http://nas.local:8080", Unreachable.cannotConnect),
            ("https://nas.local", .timedOut),
        ])
    func explicitScheme(input: String, reason: Unreachable) async throws {
        let only = try AddressParser.candidates(from: input)
        await checker.script(only[0].url, .unreachable(reason))
        await model.submit(input)
        #expect(model.state == .failed(.check(only[0], .unreachable(reason))))
        #expect(await checker.calls == [only[0].url])
    }

    @Test(
        "Unavailable and incompatible servers fail with that result",
        arguments: [
            HealthCheckResult.unavailable(SetupModelTests.health),
            .incompatible(SetupModelTests.health),
        ])
    func unavailableAndIncompatible(result: HealthCheckResult) async throws {
        let only = try AddressParser.candidates(from: "https://nas.local")
        await checker.script(only[0].url, result)
        await model.submit("https://nas.local")
        #expect(model.state == .failed(.check(only[0], result)))
    }

    @Test("A rejected HTTPS certificate fails without offering HTTP")
    func certificateRejected() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(.certificateRejected))
        await checker.script(both[1].url, .ready(health))
        await model.submit("nas.local")
        #expect(model.state == .failed(.check(both[0], .unreachable(.certificateRejected))))
        #expect(await checker.calls == [both[0].url])
    }

    @Test("Editing during a check returns to entry, and the stale result is discarded")
    func editDuringCheck() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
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
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(.other), hold: true, cancels: true)
        let first = Task { await model.submit("nas.local") }
        await checker.waitForCalls(1)
        await checker.release(both[0].url)
        await first.value
        #expect(model.state == .enteringAddress)
    }

    @Test("A new submit during a check wins over the stale result")
    func supersededCheck() async throws {
        let old = try AddressParser.candidates(from: "old.local")
        let new = try AddressParser.candidates(from: "new.local")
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

    @Test("Accepting an earlier offer does not authorise a newer one")
    func staleAcceptance() async throws {
        let a = try AddressParser.candidates(from: "a.local")
        let b = try AddressParser.candidates(from: "b.local")
        await checker.script(a[0].url, .unreachable(.cannotConnect))
        await checker.script(b[0].url, .unreachable(.cannotConnect))
        await model.submit("a.local")
        #expect(model.state == .offerInsecure(a[1]))
        model.edit()
        await model.submit("b.local")
        #expect(model.state == .offerInsecure(b[1]))
        await model.acceptInsecure(a[1])
        #expect(model.state == .offerInsecure(b[1]))
        #expect(await checker.calls == [a[0].url, b[0].url])
    }

    @Test("acceptInsecure does nothing outside the offer")
    func acceptInsecureElsewhere() async throws {
        let address = try #require(AddressParser.candidates(from: "http://nas.local").first)
        await model.acceptInsecure(address)
        #expect(model.state == .enteringAddress)
        #expect(await checker.calls.isEmpty)
    }

    @Test("edit returns to entry from a result")
    func editFromFound() async throws {
        let only = try AddressParser.candidates(from: "https://nas.local")
        await checker.script(only[0].url, .ready(health))
        await model.submit("https://nas.local")
        model.edit()
        #expect(model.state == .enteringAddress)
    }

    @Test("retry after an accepted HTTP address checks it again and offers nothing")
    func retryAcceptedHTTP() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await checker.script(both[1].url, .unreachable(.timedOut))
        await model.submit("nas.local")
        await model.acceptInsecure(both[1])
        #expect(model.state == .failed(.check(both[1], .unreachable(.timedOut))))
        await checker.script(both[1].url, .ready(health))
        await model.retry()
        #expect(model.state == .found(both[1], health))
        #expect(await checker.calls == [both[0].url, both[1].url, both[1].url])
    }

    @Test("retry of an HTTPS address typed without a scheme follows the submit flow")
    func retryHTTPS() async throws {
        let both = try AddressParser.candidates(from: "nas.local")
        await checker.script(both[0].url, .notLoveseatServer)
        await model.submit("nas.local")
        await checker.script(both[0].url, .unreachable(.cannotConnect))
        await model.retry()
        #expect(model.state == .offerInsecure(both[1]))
    }

    @Test("retry does nothing outside a failed check")
    func retryElsewhere() async {
        await model.retry()
        #expect(model.state == .enteringAddress)
        #expect(await checker.calls.isEmpty)
    }
}
