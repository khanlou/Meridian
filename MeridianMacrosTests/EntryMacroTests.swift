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
                DiagnosticSpec(message: "Use @Entry in an extension of EnvironmentValues or RequestStateValues.", line: 2, column: 5)
            ],
            macros: ["Entry": EntryMacro.self]
        )
    }
}
