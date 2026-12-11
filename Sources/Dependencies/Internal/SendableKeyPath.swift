#if compiler(>=6)
    @usableFromInline typealias SendableKeyPath<Root, Value> = KeyPath<Root, Value> & Sendable
#else
    @usableFromInline typealias SendableKeyPath<Root, Value> = KeyPath<Root, Value>
#endif
