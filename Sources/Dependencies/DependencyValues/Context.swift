import Dependency

extension DependencyValues {
    /// The current dependency context.
    ///
    /// The current ``DependencyContext`` can be used to determine how dependencies are loaded by the
    /// current runtime.
    ///
    /// It can also be overridden, for example via ``withDependencies(_:operation:)-4uz6m``, to
    /// control how dependencies will be loaded by the runtime for the duration of the override.
    ///
    /// ```swift
    /// withDependencies {
    ///   $0.context = .preview
    /// } operation: {
    ///   // Dependencies accessed here default to their "preview" value
    /// }
    /// ```
    public var context: DependencyContext {
        get { storage.mode.map(DependencyContext.init) ?? self[DependencyContextKey.self] }
        set {
            // A prepared context is a prepared value of Point-Free's key; a context set on the values is their mode
            // in rule.codes' `Dependency`.
            if DependencyValues.isPreparing {
                self[DependencyContextKey.self] = newValue
            } else {
                storage.mode = newValue.mode
            }
        }
    }
}

enum DependencyContextKey: DependencyKey {
    static let liveValue = DependencyContext.live
    static let previewValue = DependencyContext.preview
    static let testValue = DependencyContext.test
}
