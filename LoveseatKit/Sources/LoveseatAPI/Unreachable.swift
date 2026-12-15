import Foundation

/// Why a server couldn't be reached, in terms the setup screen can act on.
public enum Unreachable: Error, Sendable, Equatable {
    case timedOut
    case cannotConnect
    /// DNS found no host by that name, so plain HTTP would fail the same way.
    case hostNotFound
    case secureConnectionFailed
    /// An HTTPS server answered with a certificate that isn't trusted.
    case certificateRejected
    case insecureConnectionBlocked
    /// The address answered, but the server behind it didn't (a proxy's 502, 503 or 504).
    case gatewayError
    case other
}

extension Unreachable {
    /// Maps a transport error to what the setup screen can act on.
    init(_ error: any Error) {
        guard let error = error as? URLError else {
            self = .other
            return
        }
        switch error.code {
        case .timedOut: self = .timedOut
        case .cannotFindHost, .dnsLookupFailed: self = .hostNotFound
        case .cannotConnectToHost, .notConnectedToInternet: self = .cannotConnect
        case .secureConnectionFailed: self = .secureConnectionFailed
        case .serverCertificateUntrusted, .serverCertificateHasBadDate,
            .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid:
            self = .certificateRejected
        case .appTransportSecurityRequiresSecureConnection: self = .insecureConnectionBlocked
        default: self = .other
        }
    }
}
