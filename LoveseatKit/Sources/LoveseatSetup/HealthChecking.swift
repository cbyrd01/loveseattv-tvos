public import Foundation
public import LoveseatAPI

/// Checks one server's `/health`. The setup model depends on this, so tests can script it.
public protocol HealthChecking: Sendable {
    func check(_ base: URL) async throws(CancellationError) -> HealthCheckResult
}

extension HealthChecker: HealthChecking {}
