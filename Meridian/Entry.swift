/// Declares a keyed value in an extension of EnvironmentValues, RequestStateValues, or ParameterKeys.
/// Environment defaults are shared. Request defaults are created on first use in each request.
/// URL parameters require an explicit, non-optional type and have no default value.
@attached(peer, names: prefixed(__Key_))
@attached(accessor)
public macro Entry() = #externalMacro(module: "MeridianMacros", type: "EntryMacro")
