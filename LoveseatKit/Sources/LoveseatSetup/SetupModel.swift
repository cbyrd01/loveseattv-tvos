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
    public enum State: Equatable {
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

    /// Checks the offered HTTP address. Does nothing in any other state.
    public func acceptInsecure() async {
        guard case .offerInsecure(let address) = state else { return }
        generation += 1
        await run(address, insecureFallback: nil)
    }

    public func edit() {
        generation += 1
        set(.enteringAddress)
    }

    private func run(_ address: ServerAddress, insecureFallback: ServerAddress?) async {
        let mine = generation
        set(.checking(address))
        let result = await checker.check(address.url)
        guard mine == generation else { return }
        // The caller's task was cancelled (a view went away): the checker's result is an
        // artefact, so go back to entry instead of showing an offer or a failure.
        guard !Task.isCancelled else {
            set(.enteringAddress)
            return
        }
        switch result {
        case .ready(let health):
            set(.found(address, health))
        case .unreachable:
            if let insecureFallback {
                set(.offerInsecure(insecureFallback))
            } else {
                set(.failed(.check(address, result)))
            }
        case .unavailable, .incompatible, .notLoveseatServer:
            set(.failed(.check(address, result)))
        }
    }

    private func set(_ newState: State) {
        state = newState
        Self.log.info("setup state: \(newState.name, privacy: .public)")
    }
}
