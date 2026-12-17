import Meridian
import XCTest

extension ParameterKeys {
    @Entry var clientID: Int
    @Entry var invoiceID: Int
}

private struct InvoiceRoute: Responder {
    @URLParameter(\.clientID) var client
    @URLParameter(\.invoiceID) var invoice

    func execute() -> Response {
        "Client \(client + 1), invoice \(invoice + 1)"
    }
}

private struct MixedKeyRoute: Responder {
    @URLParameter(\.tester) var tester
    @URLParameter(\.id) var id

    func execute() -> Response {
        "\(tester): \(id)"
    }
}

final class ParameterTests: XCTestCase {
    func testTwoIntegerParameters() async throws {
        let world = try World(builder: {
            InvoiceRoute().on("/clients/\(\.clientID)/invoices/\(\.invoiceID)")
        })
        try await world.send(HTTPRequestBuilder(uri: "/clients/11/invoices/29", method: .GET))
        let response = try await world.receive()
        XCTAssertEqual(response.statusCode, .ok)
        XCTAssertEqual(response.bodyString, "Client 12, invoice 30")
    }

    func testHandwrittenKeyAndEntryInSameResponder() async throws {
        let world = try World(builder: {
            MixedKeyRoute().on("/\(\.tester)/\(\.id)")
        })
        try await world.send(HTTPRequestBuilder(uri: "/alice/report", method: .GET))
        let response = try await world.receive()
        XCTAssertEqual(response.statusCode, .ok)
        XCTAssertEqual(response.bodyString, "alice: report")
    }

    func testMixedParameters() throws {
        let matcher: RouteMatcher = "/\(\.tester)/\(\.invoiceID)/\(\.letter)"
        let header = try RequestHeader(method: .GET, uri: "/sample/42/A", headers: [])
        let route = try XCTUnwrap(matcher.matches(header))
        let context = RequestContext(header: header, matchedRoute: route)
        func extract<Key: URLParameterKey>(_ path: KeyPath<ParameterKeys, Key>) throws -> Key.DecodeType {
            let key: URLParameterExtractor<Key>.Parameters = path
            return try URLParameterExtractor<Key>.extract(from: context, parameters: key)
        }
        XCTAssertEqual(try extract(\.tester), "sample")
        typealias IDExtractor = URLParameterExtractor<ParameterKeys.Typed<Int>>
        let invoice: IDExtractor.Parameters = \.invoiceID
        XCTAssertEqual(try IDExtractor.extract(from: context, parameters: invoice), 42)
        XCTAssertThrowsError(try IDExtractor.extract(from: context, parameters: \.clientID)) { error in
            XCTAssertTrue(error is MissingURLParameterError)
        }
        XCTAssertEqual(try route.parameter(for: TesterParameterKey.self), "sample")
        XCTAssertEqual(try route.parameter(for: \.invoiceID), 42)
        XCTAssertEqual(try route.parameter(for: \.letter), .A)
        XCTAssertThrowsError(try route.parameter(for: \.clientID)) { error in
            XCTAssertTrue(error is MissingURLParameterError)
        }
        XCTAssertNil(try matcher.matches(RequestHeader(method: .GET, uri: "/sample/x/A", headers: [])))
        XCTAssertNil(try matcher.matches(RequestHeader(method: .GET, uri: "/sample/42/E", headers: [])))
    }

    func testMissingInvoiceDoesNotUseClientID() async throws {
        let world = try World(builder: {
            InvoiceRoute().on("/clients/\(\.clientID)")
        })
        try await world.send(HTTPRequestBuilder(uri: "/clients/11", method: .GET))
        let response = try await world.receive()
        XCTAssertEqual(response.statusCode, .badRequest)
        XCTAssertEqual(response.bodyString, "The endpoint expects a url parameter.")
    }
}
