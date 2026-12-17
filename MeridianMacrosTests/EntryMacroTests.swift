import MeridianMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

final class EntryMacroTests: XCTestCase {
    func testEnvironmentEntry() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry public var limit = 10
            }
            """,
            expandedSource: """
            extension EnvironmentValues {
                public var limit {
                    get {
                        self[__Key_limit.self]
                    }
                    set {
                        self[__Key_limit.self] = newValue
                    }
                }

                private enum __Key_limit: Meridian.EnvironmentKey {
                    static let defaultValue = 10
                }
            }
            """,
            macros: ["Entry": EntryMacro.self]
        )
    }

    func testOptionalRequestEntry() {
        assertMacroExpansion(
            """
            extension Meridian.RequestStateValues {
                @Entry var userID: Int?
            }
            """,
            expandedSource: """
            extension Meridian.RequestStateValues {
                var userID: Int? {
                    get {
                        self[__Key_userID.self]
                    }
                    set {
                        self[__Key_userID.self] = newValue
                    }
                }

                private struct __Key_userID: Meridian.RequestStateValues.EntryKey {
                    let initialValue: Int? = nil
                }
            }
            """,
            macros: ["Entry": EntryMacro.self]
        )
    }

    func testURLParameterEntry() {
        assertMacroExpansion(
            """
            extension Meridian.ParameterKeys {
                @Entry public var invoiceID: Int
            }
            """,
            expandedSource: """
            extension Meridian.ParameterKeys {
                public var invoiceID: Int {
                    get {
                        self.parameterValue()
                    }
                }
            }
            """,
            macros: ["Entry": EntryMacro.self]
        )
    }

    func testInvalidURLParameterEntries() {
        assertMacroExpansion(
            """
            extension ParameterKeys {
                @Entry var invoiceID: Int?
                @Entry var clientID: Int = 0
                @Entry var orderID = 42
            }
            """,
            expandedSource: """
            extension ParameterKeys {
                var invoiceID: Int?
                var clientID: Int = 0
                var orderID = 42
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "URL parameters cannot be optional.", line: 2, column: 5),
                DiagnosticSpec(message: "Declare a URL parameter with an explicit type and no default value.", line: 3, column: 5),
                DiagnosticSpec(message: "Declare a URL parameter with an explicit type and no default value.", line: 4, column: 5),
            ],
            macros: ["Entry": EntryMacro.self]
        )
    }

    func testMissingDefault() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var limit: Int
            }
            """,
            expandedSource: """
            extension EnvironmentValues {
                var limit: Int
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "Provide a default value for this @Entry property.", line: 2, column: 5)
            ],
            macros: ["Entry": EntryMacro.self]
        )
    }

    func testInvalidContainer() {
        assertMacroExpansion(
            """
            extension Other {
                @Entry var limit = 5
            }
            """,
            expandedSource: """
            extension Other {
                var limit = 5
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "Use @Entry in an extension of EnvironmentValues, RequestStateValues, or ParameterKeys.", line: 2, column: 5)
            ],
            macros: ["Entry": EntryMacro.self]
        )
    }
}
