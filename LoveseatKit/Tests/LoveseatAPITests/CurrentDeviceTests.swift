import Foundation
import Testing

@testable import LoveseatAPI

struct CurrentDeviceTests {
    private func body(id: String, pairedAt: String) -> String {
        #"{"deviceId":"\#(id)","name":"Apple TV","pairedAt":"\#(pairedAt)"}"#
    }

    @Test func decodesServerDevice() throws {
        let device = try CurrentDevice.decode(fixture("device-current"))
        #expect(device.name == "Apple TV")
        #expect(device.deviceId == UUID(uuidString: "0B7A4F7E-6F0E-4C5E-9A43-2F1D6A0C9E11"))
        let expected = Date(timeIntervalSince1970: 1_797_232_105.972)
        #expect(abs(device.pairedAt.timeIntervalSince(expected)) < 0.001)
    }

    @Test func rejectsDateWithoutFractionalSeconds() {
        let json = body(id: "0b7a4f7e-6f0e-4c5e-9a43-2f1d6a0c9e11", pairedAt: "2026-12-14T07:08:25Z")
        #expect(throws: DecodingError.self) { try CurrentDevice.decode(Data(json.utf8)) }
    }

    @Test(arguments: ["000", "001", "002", "004", "005", "007", "999"])
    func decodesEveryMillisecond(ms: String) throws {
        let json = body(id: "0b7a4f7e-6f0e-4c5e-9a43-2f1d6a0c9e11", pairedAt: "2026-12-14T07:08:25.\(ms)Z")
        let device = try CurrentDevice.decode(Data(json.utf8))
        let expected = Date(timeIntervalSince1970: 1_797_232_105 + (Double(ms) ?? 0) / 1000)
        #expect(abs(device.pairedAt.timeIntervalSince(expected)) < 0.001)
    }

    @Test func upperCaseUUIDDecodes() throws {
        let json = body(id: "0B7A4F7E-6F0E-4C5E-9A43-2F1D6A0C9E11", pairedAt: "2026-12-14T07:08:25.972Z")
        let device = try CurrentDevice.decode(Data(json.utf8))
        #expect(device.deviceId == UUID(uuidString: "0b7a4f7e-6f0e-4c5e-9a43-2f1d6a0c9e11"))
    }
}
