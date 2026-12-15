public import Foundation
import Security

/// A Keychain call failed with this `OSStatus`.
public struct KeychainError: Error, Sendable, Equatable {
    public let status: OSStatus
}

/// Keeps the credentials in one device-wide Keychain item, shared by every tvOS user on this
/// Apple TV and never synced. The address is the item's account; the token is its data.
public struct KeychainCredentialStore: CredentialStore {
    public init() {}

    static func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "io.github.cbyrd01.LoveseatTV.server",
            kSecUseUserIndependentKeychain as String: true,
        ]
    }

    static func attributes(for credentials: ServerCredentials) -> [String: Any] {
        [
            kSecAttrAccount as String: credentials.address.url.absoluteString,
            kSecValueData as String: Data(credentials.token.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
    }

    /// The credentials an item holds, or `nil` when its account isn't a stored address or its
    /// data isn't a non-empty UTF-8 token.
    static func credentials(account: String, data: Data) -> ServerCredentials? {
        guard
            let address = ServerAddress(stored: account),
            let token = String(data: data, encoding: .utf8), !token.isEmpty
        else { return nil }
        return ServerCredentials(address: address, token: token)
    }

    public func load() throws -> ServerCredentials? {
        var query = Self.baseQuery()
        query[kSecReturnAttributes as String] = true
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError(status: status) }

        guard
            let item = result as? [String: Any],
            let account = item[kSecAttrAccount as String] as? String,
            let data = item[kSecValueData as String] as? Data,
            let credentials = Self.credentials(account: account, data: data)
        else {
            try delete()
            return nil
        }
        return credentials
    }

    /// Updates the item in place, so a failed write keeps the old credentials; adds it when
    /// there is none yet.
    public func save(_ credentials: ServerCredentials) throws {
        let attributes = Self.attributes(for: credentials)
        let updated = SecItemUpdate(Self.baseQuery() as CFDictionary, attributes as CFDictionary)
        if updated == errSecSuccess { return }
        guard updated == errSecItemNotFound else { throw KeychainError(status: updated) }
        let item = Self.baseQuery().merging(attributes) { _, new in new }
        let added = SecItemAdd(item as CFDictionary, nil)
        guard added == errSecSuccess else { throw KeychainError(status: added) }
    }

    public func delete() throws {
        let status = SecItemDelete(Self.baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError(status: status)
        }
    }
}
