import Foundation
import LoveseatAPI

@testable import LoveseatSetup

/// Built once, for every test that needs a paired server and its device.
enum Fixtures {
    static let credentials: ServerCredentials = {
        guard let address = ServerAddress(stored: "https://nas.local:8080/") else {
            fatalError("The fixture address is valid.")
        }
        return ServerCredentials(address: address, token: "secret-token")
    }()

    static let device: CurrentDevice = {
        let body = """
            {"deviceId":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"Den",\
            "pairedAt":"2026-12-14T07:08:25.972Z"}
            """
        guard let device = try? CurrentDevice.decode(Data(body.utf8)) else {
            fatalError("The fixture device body is valid.")
        }
        return device
    }()
}
