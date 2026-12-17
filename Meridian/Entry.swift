/// Declares a keyed value in an extension of EnvironmentValues or RequestStateValues.
/// Environment defaults are shared. Request defaults are created on first use in each request.
@attached(peer, names: prefixed(__Key_))
@attached(accessor)
public macro Entry() = #externalMacro(module: "MeridianMacros", type: "EntryMacro")
