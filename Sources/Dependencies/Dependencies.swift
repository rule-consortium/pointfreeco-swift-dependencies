// The names of Point-Free's Dependencies library, over rule.codes' `Dependency`.
//
// `@Dependency`, `withDependencies`, `prepareDependencies` and `withEscapedDependencies` have the same names in
// `Dependency`, so the export below is all they need. The type aliases give the names that differ.

@_exported public import Dependency

/// A key that has a live value. `Dependency.Key` in rule.codes.
public typealias DependencyKey = __Dependency.Key

/// A key that has a test value and may have no live value. `Dependency.Key.Test` in rule.codes.
public typealias TestDependencyKey = __DependencyKeyTest

/// The dependency values in scope. `Dependency.Values` in rule.codes.
public typealias DependencyValues = __Dependency.Values

/// The context a value is resolved in: live, preview or test. The mode of `Dependency.Scope` in rule.codes.
public typealias DependencyContext = __Dependency.Scope.Mode
