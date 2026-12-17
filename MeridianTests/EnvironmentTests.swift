//
//  EnvironmentTests.swift
//  
//
//  Created by Soroush Khanlou on 9/3/20.
//

import XCTest
import NIO
import NIOHTTP1
@testable import Meridian

extension EnvironmentValues {
    @Entry var formatter = NumberFormatter()
}

struct EnvironmentKeyTestRoute: Responder {

    @Environment(\.formatter) var formatter
    
    func execute() throws -> Response {
        formatter.string(from: 343) ?? "formatter couldn't format"
    }
}

struct Todo: Codable, Equatable {
    let label: String
    let done: Bool
}

final class Database: Sendable {
    let todos: [Todo]
    
    init() {
        todos = [
            Todo(label: "Finish environment property wrappers", done: true),
            Todo(label: "Implement an endpoint with a \"database\"", done: true),
            Todo(label: "Profit!", done: false),
        ]
    }
}

struct EnvironmentObjectTestRoute: Responder {

    @EnvironmentObject var database: Database
    
    func execute() throws -> Response {
        JSON(database.todos)
    }
}

final class EnvironmentTests: XCTestCase {
    
    func makeWorld() throws -> World {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .spellOut
        EnvironmentValues.shared.formatter = formatter

        EnvironmentValues.shared.setObject(Database(), for: Database.self)

        return try World(builder: {
            EnvironmentKeyTestRoute()
                .on("/environmentKey")
            EnvironmentObjectTestRoute()
                .on("/environmentObject")
        })
    }

    func testHandwrittenEnvironmentKey() {
        enum TitleKey: EnvironmentKey {
            static let defaultValue: String? = "Default"
        }

        let environment = EnvironmentValues()
        XCTAssertEqual(environment[TitleKey.self], "Default")
        environment[TitleKey.self] = nil
        XCTAssertNil(environment[TitleKey.self])
    }

    func testEnvironmentKeys() async throws {
        
        let world = try self.makeWorld()

        try await world.send(HTTPRequestBuilder(uri: "/environmentKey", method: .GET))

        let response = try await world.receive()
        XCTAssertEqual(response.statusCode, .ok)
        XCTAssertEqual(response.bodyString, "three hundred forty-three")
    }
    
    func testEnivironmentObjects() async throws {
        
        let world = try self.makeWorld()
        
        try await world.send(HTTPRequestBuilder(uri: "/environmentObject", method: .GET))

        let response = try await world.receive()
        XCTAssertEqual(response.statusCode, .ok)
        let body = try XCTUnwrap(response.bodyString)

        let data = try XCTUnwrap(Data(body.utf8))

        let decoded = try JSONDecoder().decode([Todo].self, from: data)

        XCTAssertEqual(decoded, Database().todos)

    }
}
