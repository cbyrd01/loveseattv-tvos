public import LoveseatAPI
public import Observation
import os

/// Why setup stopped without finding a server.
public enum SetupFailure: Sendable, Equatable {
    case address(AddressError)
    case check(ServerAddress, HealthCheckResult)
}

/// Drives the first-run screen: parse the address, check `/health`, offer plain HTTP only when
/// HTTPS was unreachable for an address typed without a scheme, and show what was found.
@MainActor @Observable
public final class SetupModel {
    public enum State: Equatable, Sendable {
        case enteringAddress
        case checking(ServerAddress)
        case offerInsecure(ServerAddress)
        case found(ServerAddress, Health)
        case failed(SetupFailure)

        /// The case name alone, safe to log.
        var name: StaticString {
            switch self {
            case .enteringAddress: "enteringAddress"
            case .checking: "checking"
            case .offerInsecure: "offerInsecure"
            case .found: "found"
            case .failed: "failed"
            }
        }
    }

    public private(set) var state: State = .enteringAddress

    private let checker: any HealthChecking
    /// Bumped by every new action, so a check that finishes late can tell it was superseded.
    private var generation = 0
    /// The HTTP address offered if the last-checked address turns out unreachable, if any.
    private var lastFallback: ServerAddress?
    private static let log = Logger(subsystem: "io.github.cbyrd01.LoveseatTV", category: "setup")

    public init(checker: any HealthChecking) {
        self.checker = checker
    }

    public func submit(_ input: String) async {
        generation += 1
        let candidates: [ServerAddress]
        do {
            candidates = try AddressParser.candidates(from: input)
        } catch {
            set(.failed(.address(error)))
            return
        }
        guard let first = candidates.first else {
            set(.failed(.address(.invalid)))
            return
        }
        await run(first, insecureFallback: candidates.dropFirst().first)
    }

    /// Checks the HTTP address the person accepted. Does nothing unless `offered` is the offer
    /// on screen, so a late acceptance of an earlier offer can't authorise a newer one.
    public func acceptInsecure(_ offered: ServerAddress) async {
        guard state == .offerInsecure(offered) else { return }
        generation += 1
        await run(offered, insecureFallback: nil)
    }

    /// Checks the address that just failed again, with the same fallback it had the first time,
    /// so an HTTP address the person accepted isn't swapped for an HTTPS attempt. Does nothing
    /// unless a check has failed.
    public func retry() async {
        guard case .failed(.check(let address, _)) = state else { return }
        generation += 1
        await run(address, insecureFallback: lastFallback)
    }

    public func edit() {
        generation += 1
        set(.enteringAddress)
    }

    private func run(_ address: ServerAddress, insecureFallback: ServerAddress?) async {
        let mine = generation
        lastFallback = insecureFallback
        set(.checking(address))
        let result: HealthCheckResult
        do {
            result = try await checker.check(address.url)
        } catch {
            // The check was cancelled (a view went away): go back to entry, unless a newer
            // action already moved on.
            if mine == generation { set(.enteringAddress) }
            return
        }
        guard mine == generation else { return }
        switch (result, insecureFallback) {
        case (.ready(let health), _):
            set(.found(address, health))
        case (.unreachable(let reason), let fallback?)
        where Self.offersInsecure(after: reason, at: address):
            set(.offerInsecure(fallback))
        default:
            set(.failed(.check(address, result)))
        }
    }

    /// Plain HTTP is worth offering only when nothing answered over HTTPS, and never for a
    /// `.ts.net` host, which App Transport Security blocks over HTTP.
    private static func offersInsecure(after reason: Unreachable, at address: ServerAddress) -> Bool {
        switch reason {
        case .cannotConnect, .timedOut, .secureConnectionFailed: !address.isTailscale
        case .certificateRejected, .insecureConnectionBlocked, .hostNotFound, .gatewayError, .other:
            false
        }
    }

    private func set(_ newState: State) {
        state = newState
        Self.log.info("setup state: \(newState.name, privacy: .public)")
    }
}
