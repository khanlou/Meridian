import Meridian
import XCTest

private final class EntryObject: Sendable {}

extension EnvironmentValues {
    @Entry fileprivate var pageSize = 25
    @Entry fileprivate var title: String? = "Default"
    @Entry fileprivate var objectForTesting = EntryObject()
}

extension RequestStateValues {
    @Entry fileprivate var pageSize = 10
    @Entry fileprivate var title: String? = "Untitled"
    @Entry fileprivate var objectForTesting = EntryObject()
    @Entry fileprivate var userID: Int?
    @Entry fileprivate var events: [String] = []
}

private struct EntryMiddleware: Middleware {
    @RequestState(\.events) var events
    @RequestState(\.userID) var userID

    func execute(next: Responder) async throws -> Response {
        events.append("middleware")
        userID = 42
        let response = try await next.execute()
        events.append("after")
        return response
    }
}

private struct EntryRoute: Responder {
    @Environment(\.pageSize) var pageSize
    @RequestState(\.events) var events
    @RequestState(\.userID) var userID

    func execute() -> Response {
        events.append("user \(userID ?? 0), size \(pageSize)")
        return EntryResponse().statusCode(.ok)
    }
}

private struct EntryResponse: Response {
    @RequestState(\.events) var events

    func body() -> Data {
        Data(events.joined(separator: ", ").utf8)
    }
}

final class EntryTests: XCTestCase {
    private func makeContext() throws -> RequestContext {
        try RequestContext(header: .init(method: .GET, uri: "/", headers: []), matchedRoute: nil)
    }

    func testObjectLifetime() throws {
        let first = try makeContext()
        let second = try makeContext()
        XCTAssertTrue(first.environment.objectForTesting === second.environment.objectForTesting)
        XCTAssertTrue(first.requestState.objectForTesting === first.requestState.objectForTesting)
        XCTAssertFalse(first.requestState.objectForTesting === second.requestState.objectForTesting)
    }

    func testKeyPathOverridesAndOptionalDefaults() throws {
        let context = try makeContext()
        let environment = context.environment
        defer { environment.title = "Default" }
        XCTAssertEqual(environment.title, "Default")
        environment.set(\.title, nil)
        XCTAssertNil(environment.title)

        let state = context.requestState
        XCTAssertNil(state.userID)
        XCTAssertEqual(state.title, "Untitled")
        state.title = nil
        XCTAssertNil(state.title)
        state.pageSize = 50
        XCTAssertEqual(state.pageSize, 50)
        XCTAssertEqual(environment.pageSize, 25)
        XCTAssertEqual(try makeContext().requestState.pageSize, 10)
    }

    func testEntriesInMiddlewareResponderAndResponse() async throws {
        let world = try World(builder: {
            EntryRoute().on(.root)
        }, middlewareProducers: [EntryMiddleware.init])

        for _ in 0..<2 {
            try await world.send(HTTPRequestBuilder(uri: "/", method: .GET))
            let response = try await world.receive()
            XCTAssertEqual(response.bodyString, "middleware, user 42, size 25, after")
        }
    }
}
