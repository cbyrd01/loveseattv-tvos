import Foundation
import Testing

@testable import LoveseatAPI

struct URLSessionTransportTests {
    @Test func sessionHasATotalDeadlineAndNoStorage() {
        let configuration = URLSessionTransport.makeConfiguration()
        #expect(URLSessionTransport.deadline == 10)
        #expect(configuration.timeoutIntervalForRequest == URLSessionTransport.deadline)
        #expect(configuration.timeoutIntervalForResource == URLSessionTransport.deadline)
        #expect(configuration.urlCache == nil)
        #expect(configuration.httpCookieStorage == nil)
        #expect(configuration.httpShouldSetCookies == false)
    }

    @Test(arguments: [
        ("https://a.example/", "https://a.example/other", true),
        ("https://a.example/", "https://A.Example:443/", true),
        ("http://a.example/", "http://a.example:80/x", true),
        ("https://a.example/", "http://a.example/", false),
        ("http://a.example/", "https://a.example/", false),
        ("https://a.example/", "https://b.example/", false),
        ("https://a.example/", "https://a.example:8443/", false),
        ("http://a.example/", "http://a.example:8080/", false),
    ])
    func redirectDecision(from: String, to: String, allowed: Bool) throws {
        let source = try #require(URL(string: from))
        let target = try #require(URL(string: to))
        #expect(URLSessionTransport.allowsRedirect(from: source, to: target) == allowed)
    }
}
