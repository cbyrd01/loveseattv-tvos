import Foundation
import Security
import Testing

@testable import LoveseatSetup

struct KeychainCredentialStoreTests {
    @Test("The base query targets the device-wide generic password for this app")
    func baseQueryUsesUserIndependentKeychain() {
        let query = KeychainCredentialStore.baseQuery()
        #expect(query[kSecClass as String] as? String == kSecClassGenericPassword as String)
        #expect(query[kSecAttrService as String] as? String == "io.github.cbyrd01.LoveseatTV.server")
        #expect(query[kSecUseUserIndependentKeychain as String] as? Bool == true)
    }

    @Test("The item is this-device-only and unsynced, with the address and token as stored")
    func attributesAreDeviceOnlyAndUnsynced() throws {
        let address = try #require(ServerAddress(stored: "https://nas.local:8080/"))
        let attributes = KeychainCredentialStore.attributes(
            for: ServerCredentials(address: address, token: "tok"))
        #expect(
            attributes[kSecAttrAccessible as String] as? String
                == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
        #expect(attributes[kSecAttrSynchronizable as String] == nil)
        #expect(attributes[kSecAttrAccount as String] as? String == "https://nas.local:8080/")
        #expect(attributes[kSecValueData as String] as? Data == Data("tok".utf8))
    }

    @Test("A readable item gives its credentials")
    func readableItem() throws {
        let credentials = KeychainCredentialStore.credentials(
            account: "https://nas.local/", data: Data("tok".utf8))
        #expect(
            credentials
                == ServerCredentials(
                    address: try #require(ServerAddress(stored: "https://nas.local/")), token: "tok"))
    }

    @Test("An unreadable item gives nil")
    func unreadableItemIsDiscarded() {
        #expect(KeychainCredentialStore.credentials(account: "nope", data: Data("tok".utf8)) == nil)
        #expect(
            KeychainCredentialStore.credentials(account: "https://nas.local/", data: Data([0xFF, 0xFE]))
                == nil)
        #expect(KeychainCredentialStore.credentials(account: "https://nas.local/", data: Data()) == nil)
    }
}
