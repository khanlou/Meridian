import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

@main
struct MeridianPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [EntryMacro.self]
}

public struct EntryMacro: PeerMacro, AccessorMacro {
    private struct StoredEntry {
        let key: TokenSyntax
        let annotation: TypeAnnotationSyntax?
        let value: ExprSyntax

        init(_ identifier: TokenSyntax, binding: PatternBindingSyntax) throws {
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

    private enum Entry {
        case environment(StoredEntry)
        case requestState(StoredEntry)
        case parameter

        init(_ declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws {
            guard let variable = declaration.as(VariableDeclSyntax.self),
                  variable.bindingSpecifier.tokenKind == .keyword(.var),
                  !variable.modifiers.contains(where: { $0.name.text == "static" || $0.name.text == "class" }),
                  variable.bindings.count == 1,
                  let binding = variable.bindings.first,
                  binding.accessorBlock == nil,
                  let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier else {
                throw MacroExpansionErrorMessage("Use @Entry on a single stored instance variable.")
            }

            let container = context.lexicalContext.first?.as(ExtensionDeclSyntax.self)?.extendedType
            let name = container?.as(IdentifierTypeSyntax.self)?.name ?? container?.as(MemberTypeSyntax.self)?.name
            switch name?.text {
            case "EnvironmentValues":
                self = .environment(try StoredEntry(identifier, binding: binding))
            case "RequestStateValues":
                self = .requestState(try StoredEntry(identifier, binding: binding))
            case "ParameterKeys":
                guard binding.initializer == nil, let type = binding.typeAnnotation?.type else {
                    throw MacroExpansionErrorMessage("Declare a URL parameter with an explicit type and no default value.")
                }
                guard !type.is(OptionalTypeSyntax.self), !type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) else {
                    throw MacroExpansionErrorMessage("URL parameters cannot be optional.")
                }
                self = .parameter
            default:
                throw MacroExpansionErrorMessage("Use @Entry in an extension of EnvironmentValues, RequestStateValues, or ParameterKeys.")
            }
        }
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        switch try Entry(declaration, in: context) {
        case .parameter:
            return []
        case .environment(let entry):
            return [
                """
                private enum \(entry.key): Meridian.EnvironmentKey {
                    static let defaultValue\(entry.annotation) = \(entry.value)
                }
                """
            ]
        case .requestState(let entry):
            return [
                """
                private struct \(entry.key): Meridian.RequestStateValues.EntryKey {
                    let initialValue\(entry.annotation) = \(entry.value)
                }
                """
            ]
        }
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        // The peer expansion reports invalid declarations.
        guard let entry = try? Entry(declaration, in: context) else { return [] }
        switch entry {
        case .parameter:
            return ["get { self.parameterValue() }"]
        case .environment(let stored), .requestState(let stored):
            return [
                "get { self[\(stored.key).self] }",
                "set { self[\(stored.key).self] = newValue }",
            ]
        }
    }
}
