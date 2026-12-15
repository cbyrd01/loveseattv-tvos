public import Foundation
import LoveseatAPI

/// The words the setup screens show, in the design language's voice: second person, no blame,
/// what happened and what to do. Each message is one whole string so translators can reorder it.
public enum SetupMessages {
    /// The most characters of a server's version shown on screen. The server is untrusted.
    static let maxVersionLength = 32
    /// The most characters of a device name shown on screen. The server is untrusted.
    static let maxNameLength = 64

    public static let notEncrypted = LocalizedStringResource(
        "Not encrypted on your network.", bundle: #bundle,
        comment: "Shown under a found server that was reached over http://.")

    public static func text(for notice: AppSession.Notice) -> LocalizedStringResource {
        switch notice {
        case .revoked:
            LocalizedStringResource(
                "This Apple TV is no longer paired.", bundle: #bundle,
                comment: "Shown above the address field after the server dropped this Apple TV.")
        }
    }

    /// What the address field starts with: the address of a server that dropped this Apple TV.
    public static func prefill(for address: ServerAddress?) -> String {
        address?.url.absoluteString ?? ""
    }

    public static let offerInsecure = LocalizedStringResource(
        "Your server didn't answer at its https:// address. You can use http://, but your connection won't be encrypted on your network.",
        bundle: #bundle,
        comment: "Offer to fall back to plain HTTP, with Use HTTP and Change Address buttons.")

    public static func found(version: String) -> LocalizedStringResource {
        let version = displayVersion(version)
        return LocalizedStringResource(
            "Found your server, version \(version).", bundle: #bundle,
            comment: "Setup succeeded. The placeholder is the server's version, such as 0.1.0.")
    }

    /// The screen title for a failure: what failed, in sentence case.
    public static func title(for failure: SetupFailure) -> LocalizedStringResource {
        switch failure {
        case .address:
            LocalizedStringResource(
                "Find your server", bundle: #bundle,
                comment: "Screen title when the address needs fixing.")
        case .check(_, .unreachable(.certificateRejected)), .check(_, .notLoveseatServer),
            .check(_, .unavailable), .check(_, .incompatible), .check(_, .ready):
            LocalizedStringResource(
                "Check your server", bundle: #bundle,
                comment: "Screen title when the address answered but the server isn't usable.")
        case .check(_, .unreachable):
            LocalizedStringResource(
                "Couldn't connect", bundle: #bundle,
                comment: "Screen title when nothing answered at the address.")
        }
    }

    /// Whether Change Address belongs beside Try Again: for every failure except a check that
    /// found the server ready or only not ready yet (`.unavailable`), where waiting is the fix.
    /// A mistyped address is unreachable too, so every unreachable result qualifies.
    public static func offersChangeAddress(for failure: SetupFailure) -> Bool {
        switch failure {
        case .check(_, .ready), .check(_, .unavailable): false
        case .address, .check: true
        }
    }

    /// Whether Change Address takes the initial focus: Try Again can't succeed when the system
    /// blocks the address itself.
    public static func prefersChangeAddress(for failure: SetupFailure) -> Bool {
        if case .check(_, .unreachable(.insecureConnectionBlocked)) = failure { return true }
        return false
    }

    public static func text(for failure: SetupFailure) -> LocalizedStringResource {
        switch failure {
        case .address(let error): return text(for: error)
        case .check(let address, let result): return text(for: result, at: address)
        }
    }

    private static func text(for error: AddressError) -> LocalizedStringResource {
        switch error {
        case .empty:
            LocalizedStringResource(
                "Enter your server's address.", bundle: #bundle,
                comment: "Setup error: the address field was empty.")
        case .unsupportedScheme:
            LocalizedStringResource(
                "Use an address that starts with https:// or http://.", bundle: #bundle,
                comment: "Setup error: the address used a scheme other than http or https.")
        case .credentialsNotAllowed:
            LocalizedStringResource(
                "Leave the username and password out of the address.", bundle: #bundle,
                comment: "Setup error: the address had user:password@ in it.")
        case .malformedScheme:
            LocalizedStringResource(
                "Check the start of the address. It should begin with http:// or https://, or leave that part out.",
                bundle: #bundle,
                comment: "Setup error: the address began with http or https but not followed by ://.")
        case .invalid:
            LocalizedStringResource(
                "That doesn't look like a server address. Check it, then try again.",
                bundle: #bundle, comment: "Setup error: the text isn't a usable host and port.")
        }
    }

    private static func text(for result: HealthCheckResult, at address: ServerAddress)
        -> LocalizedStringResource
    {
        switch result {
        case .unreachable(let reason): return text(for: reason, at: address)
        case .notLoveseatServer:
            return LocalizedStringResource(
                "Something answered, but it isn't a LoveseatTV server. Check the address.",
                bundle: #bundle, comment: "Setup error: the address answered, but not as LoveseatTV.")
        case .unavailable(let health):
            let version = displayVersion(health.version)
            return LocalizedStringResource(
                "Your server (version \(version)) is on but not ready. Check its logs, then try again.",
                bundle: #bundle,
                comment: "Setup error. The placeholder is the server's version, such as 0.1.0.")
        case .incompatible(let health):
            let version = displayVersion(health.version)
            let minimum = ServerRequirement.current.minimum
            return LocalizedStringResource(
                "Your server is version \(version); this app needs \(minimum.major).\(minimum.minor). Update one of them to match.",
                bundle: #bundle,
                comment:
                    "Setup error. The first placeholder is the server's version, the second the version this app needs."
            )
        case .ready(let health):
            return found(version: health.version)
        }
    }

    private static func text(for reason: Unreachable, at address: ServerAddress)
        -> LocalizedStringResource
    {
        switch reason {
        case .insecureConnectionBlocked:
            return LocalizedStringResource(
                "This Apple TV won't use that address without encryption. Try its https:// address.",
                bundle: #bundle, comment: "Setup error: the system blocked a plain http:// address.")
        case .hostNotFound:
            return address.isTailscale
                ? LocalizedStringResource(
                    "Couldn't find that Tailscale name. Check that Tailscale is connected on this Apple TV and that the address is right.",
                    bundle: #bundle,
                    comment: "Setup error: no host has that Tailscale (.ts.net) name.")
                : LocalizedStringResource(
                    "Couldn't find a server by that name. Check that it's on and that the address is right, then try again.",
                    bundle: #bundle, comment: "Setup error: no host has the typed name.")
        case .gatewayError:
            return LocalizedStringResource(
                "Your address answered, but your server behind it didn't. Check that it's on, then try again.",
                bundle: #bundle,
                comment: "Setup error: a proxy or gateway answered with an error for the server behind it.")
        case .certificateRejected:
            return LocalizedStringResource(
                "Your server's certificate isn't trusted by this Apple TV. Fix the certificate, or enter its http:// address to connect without encryption.",
                bundle: #bundle,
                comment: "Setup error: the https:// server's certificate was rejected.")
        case .timedOut, .cannotConnect, .secureConnectionFailed, .other:
            return address.isTailscale
                ? LocalizedStringResource(
                    "Can't reach your server. Check that it's on, then try again. Check that Tailscale is connected on this Apple TV.",
                    bundle: #bundle, comment: "Setup error for a Tailscale (.ts.net) address.")
                : LocalizedStringResource(
                    "Can't reach your server. Check that it's on, then try again.",
                    bundle: #bundle, comment: "Setup error: nothing answered.")
        }
    }

    /// A server's version trimmed for the screen.
    public static func displayVersion(_ version: String) -> String {
        let (text, cut) = sanitise(version, keeping: isVersionScalar, limit: maxVersionLength)
        if text.isEmpty { return "?" }
        return cut ? text + "…" : text
    }

    /// A server-supplied device name trimmed for the screen: control, format (bidi, zero-width)
    /// and line-separator characters dropped, whitespace trimmed, capped at `maxNameLength`.
    /// Nil when nothing is left.
    public static func displayName(_ name: String) -> String? {
        let text = sanitise(name, keeping: isNameScalar, limit: maxNameLength).text
        return text.isEmpty ? nil : text
    }

    /// The scalars of untrusted `text` that pass `keeping`, trimmed of whitespace and capped at
    /// `limit` characters and at four times `limit` scalars, so a letter with thousands of
    /// combining marks can't pass. `cut` says the cap shortened it.
    private static func sanitise(
        _ text: String, keeping: (Unicode.Scalar) -> Bool, limit: Int
    ) -> (text: String, cut: Bool) {
        let scalarLimit = 4 * limit
        let kept = Array(text.unicodeScalars.lazy.filter(keeping).prefix(scalarLimit + 1))
        let capped = String(String.UnicodeScalarView(kept.prefix(scalarLimit)))
            .trimmingCharacters(in: .whitespaces)
        let cut = kept.count > scalarLimit || capped.count > limit
        return (String(capped.prefix(limit)), cut)
    }

    private static func isNameScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control, .format, .lineSeparator, .paragraphSeparator, .surrogate, .privateUse,
            .unassigned:
            false
        default: true
        }
    }

    /// The characters a semantic version uses: ASCII letters and digits, `.`, `-`, `+` and `_`.
    /// Anything else (line breaks, controls, bidi overrides, combining marks) is the server's
    /// text taking over the screen, so it is dropped.
    private static func isVersionScalar(_ scalar: Unicode.Scalar) -> Bool {
        scalar.isASCII
            && (scalar.properties.isAlphabetic || ("0"..."9").contains(scalar)
                || ".-+_".unicodeScalars.contains(scalar))
    }
}
