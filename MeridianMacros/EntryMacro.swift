import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

@main
struct MeridianPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [EntryMacro.self]
}

public struct EntryMacro: PeerMacro, AccessorMacro {
    private struct Entry {
        let key: TokenSyntax
        let annotation: TypeAnnotationSyntax?
        let value: ExprSyntax
        let isRequestState: Bool

        init(_ declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws {
            let container = context.lexicalContext.first?.as(ExtensionDeclSyntax.self)?.extendedType
            let name = container?.as(IdentifierTypeSyntax.self)?.name ?? container?.as(MemberTypeSyntax.self)?.name
            guard name?.text == "EnvironmentValues" || name?.text == "RequestStateValues" else {
                throw MacroExpansionErrorMessage("Use @Entry in an extension of EnvironmentValues or RequestStateValues.")
            }
            isRequestState = name?.text == "RequestStateValues"

            guard let variable = declaration.as(VariableDeclSyntax.self),
                  variable.bindingSpecifier.tokenKind == .keyword(.var),
                  !variable.modifiers.contains(where: { $0.name.text == "static" || $0.name.text == "class" }),
                  variable.bindings.count == 1,
                  let binding = variable.bindings.first,
                  binding.accessorBlock == nil,
                  let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier else {
                throw MacroExpansionErrorMessage("Use @Entry on a single stored instance variable.")
            }
            let property = identifier.text.filter { $0 != "`" }
            key = .identifier("__Key_" + property)
            annotation = binding.typeAnnotation?.trimmed
            if let initializer = binding.initializer {
                value = initializer.value.trimmed
            } else if annotation?.type.is(OptionalTypeSyntax.self) == true {
                value = "nil"
            } else {
                throw MacroExpansionErrorMessage("Provide a default value for this @Entry property.")
            }
        }
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let entry = try Entry(declaration, in: context)
        if entry.isRequestState {
            return [
                """
                private struct \(entry.key): Meridian.RequestStateValues.EntryKey {
                    let initialValue\(entry.annotation) = \(entry.value)
                }
                """
            ]
        }
        return [
            """
            private enum \(entry.key): Meridian.EnvironmentKey {
                static let defaultValue\(entry.annotation) = \(entry.value)
            }
            """
        ]
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        // The peer expansion reports invalid declarations.
        guard let entry = try? Entry(declaration, in: context) else { return [] }
        return [
            "get { self[\(entry.key).self] }",
            "set { self[\(entry.key).self] = newValue }",
        ]
    }
}
