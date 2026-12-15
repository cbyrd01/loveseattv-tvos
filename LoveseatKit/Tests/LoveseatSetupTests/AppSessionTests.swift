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
        #expect(session.state == .paired(credentials, .known(device)))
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
        #expect(session.state == .paired(credentials, .unreachable))
        #expect(store.current == credentials)
    }

    @Test func unexpectedAtLaunchStaysPaired() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(.unexpected))
        await session.start()
        #expect(session.state == .paired(credentials, .unexpected))
        #expect(store.current == credentials)
    }

    @Test func cancelledLaunchCheckChangesNothing() async {
        let store = FakeCredentialStore(credentials)
        let session = AppSession(store: store, devices: FakeDevices(nil))
        await session.start()
        #expect(session.state == .paired(credentials, .checking))
        #expect(store.current == credentials)
    }

    @Test func launchEntersPairedBeforeTheServerAnswers() async {
        let devices = FakeDevices(.paired(device), hold: true)
        let session = AppSession(store: FakeCredentialStore(credentials), devices: devices)
        let launch = Task { await session.start() }
        #expect(await devices.waitForCheck())
        #expect(session.state == .paired(credentials, .checking))
        devices.release()
        await launch.value
        #expect(session.state == .paired(credentials, .known(device)))
    }

    @Test func checkingLastsOnlyTheKeychainRead() async {
        let devices = FakeDevices(.paired(device))
        let session = AppSession(store: FakeCredentialStore(), devices: devices)
        await session.start()
        #expect(session.state == .setup(notice: nil, address: nil))
        #expect(devices.checkCount == 0)
    }

    @Test func lateDeviceAfterForgetChangesNothing() async {
        let store = FakeCredentialStore(credentials)
        let devices = FakeDevices(.paired(device), hold: true)
        let session = AppSession(store: store, devices: devices)
        let launch = Task { await session.start() }
        #expect(await devices.waitForCheck())
        await session.forget()
        devices.release()
        await launch.value
        #expect(session.state == .setup(notice: nil, address: nil))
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
        #expect(session.state == .paired(credentials, .known(device)))
    }

    @Test func didPairWithoutADeviceIsChecking() throws {
        let session = AppSession(store: FakeCredentialStore(), devices: FakeDevices(.unexpected))
        try session.didPair(credentials, device: nil)
        #expect(session.state == .paired(credentials, .checking))
    }

    @Test func stateDescriptionIsTheCaseNameOnly() {
        #expect(String(describing: AppSession.State.checking) == "checking")
        #expect(
            String(describing: AppSession.State.setup(notice: .revoked, address: credentials.address))
                == "setup")
        let paired = AppSession.State.paired(credentials, .known(device))
        #expect(String(describing: paired) == "paired")
        #expect("\(paired)" == "paired")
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
        #expect(devices.forgetCalls.first?.base == credentials.address.url)
        #expect(devices.forgetCalls.first?.token == credentials.token)
        #expect(store.current == nil)
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func forgetStillLeavesWhenDeleteFails() async {
        let store = FakeCredentialStore(credentials, failDelete: true)
        let devices = FakeDevices(.paired(device))
        let session = AppSession(store: store, devices: devices)
        await session.start()
        await session.forget()
        #expect(store.deleteCount == 1)
        #expect(devices.forgetCount == 1)
        #expect(session.state == .setup(notice: nil, address: nil))
    }

    @Test func forgetOutsidePairedDoesNothing() async {
        let store = FakeCredentialStore()
        let devices = FakeDevices(.unexpected)
        let session = AppSession(store: store, devices: devices)
        await session.forget()
        #expect(session.state == .checking)
        #expect(store.deleteCount == 0)
        #expect(devices.forgetCount == 0)
    }

    @Test func forgetLeavesPairedBeforeTheServerCallSoASecondOneDoesNothing() async throws {
        let store = FakeCredentialStore(credentials)
        let devices = FakeDevices(.paired(device), holdForget: true)
        let session = AppSession(store: store, devices: devices)
        await session.start()
        let first = Task { await session.forget() }
        defer { devices.release() }
        #expect(await devices.waitForForget())
        try #require(session.state == .setup(notice: nil, address: nil))
        #expect(store.current == nil)
        await session.forget()
        devices.release()
        await first.value
        #expect(devices.forgetCount == 1)
        #expect(store.deleteCount == 1)
    }

    @Test func pairingDuringTheLaunchCheckWinsOverALateRevoked() async throws {
        let old = credentials
        let store = FakeCredentialStore(old)
        let devices = FakeDevices(.revoked, hold: true)
        let session = AppSession(store: store, devices: devices)
        let launch = Task { await session.start() }
        #expect(await devices.waitForCheck())
        let address = try #require(ServerAddress(stored: "https://other.local/"))
        let fresh = ServerCredentials(address: address, token: "new-token")
        try session.didPair(fresh, device: nil)
        devices.release()
        await launch.value
        #expect(session.state == .paired(fresh, .checking))
        #expect(store.current == fresh)
        #expect(store.deleteCount == 0)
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
