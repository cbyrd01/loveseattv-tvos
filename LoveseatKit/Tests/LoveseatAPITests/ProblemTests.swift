import Foundation
import Testing

@testable import LoveseatAPI

struct ProblemTests {
    @Test func problemNameIsFragment() throws {
        let problem = try JSONDecoder().decode(Problem.self, from: fixture("problem-unauthorized"))
        #expect(problem.name == "unauthorized")
        #expect(problem.status == 401)
        #expect(problem.title == "Unauthorized")
    }

    @Test func aboutBlankHasNoName() throws {
        let json = #"{"type":"about:blank","title":"Not Found","status":404}"#
        let problem = try JSONDecoder().decode(Problem.self, from: Data(json.utf8))
        #expect(problem.name == nil)
    }

    @Test func mediaType() {
        #expect(Problem.mediaType == "application/problem+json")
    }
}
