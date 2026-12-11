import IssueReporting

public protocol DependencyKey<Value>: TestDependencyKey {
    static var liveValue: Value { get }

    associatedtype Value = Self

    static var previewValue: Value { get }

    static var testValue: Value { get }
}

extension DependencyKey {
    public static var previewValue: Value { Self.liveValue }

    public static var testValue: Value {
        #if DEBUG
            guard !DependencyValues.isSetting
            else { return Self.previewValue }

            var dependencyDescription = ""
            if let fileID = DependencyValues.currentDependency.fileID,
                let line = DependencyValues.currentDependency.line
            {
                dependencyDescription.append(
                    """
                      Location:
                        \(fileID):\(line)

                    """
                )
            }
            dependencyDescription.append(
                Self.self == Value.self
                    ? """
                      Dependency:
                        \(typeName(Value.self))
                    """
                    : """
                      Key:
                        \(typeName(Self.self))
                      Value:
                        \(typeName(Value.self))
                    """
            )

            let (argument, override) =
                DependencyValues.currentDependency.name
                .map {
                    "\($0)" == "subscript(key:)"
                        ? ("@Dependency(\(typeName(Self.self)).self)", "'\(typeName(Self.self)).self'")
                        : ("@Dependency(\\.\($0))", "'\($0)'")
                }
                ?? ("A dependency", "the dependency")

            reportIssue(
                """
                \(argument) has no test implementation, but was accessed from a test context:

                \(dependencyDescription)

                Dependencies registered with the library are not allowed to use their default, live \
                implementations when run from tests.

                To fix, override \(override) with a test value. If you are using the \
                Composable Architecture, mutate the 'dependencies' property on your 'TestStore'. \
                Otherwise, use 'withDependencies' to define a scope for the override. If you'd like to \
                provide a default value for all tests, implement the 'testValue' requirement of the \
                'DependencyKey' protocol.
                """
            )
        #endif
        return Self.previewValue
    }
}
