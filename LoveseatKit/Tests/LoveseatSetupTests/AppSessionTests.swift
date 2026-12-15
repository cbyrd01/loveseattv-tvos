import Foundation
import Testing

@testable import LoveseatAPI
@testable import LoveseatSetup

@MainActor
struct AppSessionTests {
    let credentials: ServerCredentials
    let device: CurrentDevice

    init() throws {
        let address = try #require(ServerAddress(stored: "https://nas.local:8080/"))
        credentials = ServerCredentials(address: address, token: "secret-token")
        let body = """
            {"deviceId":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"Den",\
            "pairedAt":"2026-12-14T07:08:25.972Z"}
            """
        device = try CurrentDevice.decode(Data(body.utf8))
    }

    @Test func noItemGoesToSetup() async {
        let session = AppSession(store: FakeCredentialStore(), devices: FakeDevices(.unexpected))
        await session.start()
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func pairedItemChecksAndEnters() async {
        let session = AppSession(
            store: FakeCredentialStore(credentials), devices: FakeDevices(.paired(device)))
        await session.start()
        #expect(session.state == .paired(credentials, device))
    }

    @Test func revokedAtLaunchDropsTokenKeepsAddress() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(.revoked))
        await session.start()
        #expect(store.current == nil)
        #expect(session.state == .setup(notice: .revoked, address: credentials.address))
    }

    @Test func unreachableAtLaunchStaysPaired() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(.unreachable(.timedOut)))
        await session.start()
        #expect(session.state == .paired(credentials, nil))
        #expect(store.current == credentials)
    }

    @Test func unexpectedAtLaunchStaysPaired() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        await session.start()
        #expect(session.state == .paired(credentials, nil))
        #expect(store.current == credentials)
    }

    @Test func cancelledLaunchCheckChangesNothing() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(nil))
        await session.start()
        #expect(session.state == .checking)
        #expect(store.current == credentials)
    }

    @Test func storeErrorAtLaunchGoesToSetup() async {
        let session = AppSession(
            store: FakeCredentialStore(credentials, failLoad: true), devices: FakeDevices(.unexpected))
        await session.start()
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func startFromAnotherStateDoesNothing() async {
        let store = FakeCredentialStore()
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        await session.start()
        try? store.save(credentials)
        await session.start()
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func didPairSavesAndEnters() throws {
        let store = FakeCredentialStore()
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        try session.didPair(credentials, device: device)
        #expect(store.current == credentials)
        #expect(session.state == .paired(credentials, device))
    }

    @Test func didPairThrowsAndStaysPutWhenSaveFails() {
        let store = FakeCredentialStore()
        store.failSaves()
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        #expect(throws: StoreFailure.self) { try session.didPair(credentials, device: nil) }
        #expect(session.state == .checking)
    }

    @Test func forgetDeletesEvenWhenServerUnreachable() async {
        let store = FakeCredentialStore(credentials)
        let devices = FakeDevices(.unreachable(.timedOut))
        let session = AppSession(store: store, devices: devices)
        await session.start()
        await session.forget()
        #expect(devices.forgetCount == 1)
        #expect(store.current == nil)
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func forgetStillLeavesWhenDeleteFails() async {
        let store = FakeCredentialStore(credentials, failDelete: true)
        let session = AppSession(store: store, devices: FakeDevices(.paired(device)))
        await session.start()
        await session.forget()
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func handleRevokedDropsTokenKeepsAddress() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(.paired(device)))
        await session.start()
        session.handleRevoked()
        #expect(store.current == nil)
        #expect(session.state == .setup(notice: .revoked, address: credentials.address))
    }

    @Test func handleRevokedOutsidePairedDoesNothing() async {
        let store = FakeCredentialStore()
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        session.handleRevoked()
        #expect(session.state == .checking)
        #expect(store.deleteCount == 0)
    }
}
