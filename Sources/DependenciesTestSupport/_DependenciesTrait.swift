#if canImport(Testing) && compiler(>=6)
    import ConcurrencyExtras
    public import Dependencies
    public import Testing

    #if compiler(>=6.1)
        @_documentation(visibility: private)
        @frozen public struct _DependenciesTrait: TestScoping, TestTrait, SuiteTrait {
            let updateValues: @Sendable (inout DependencyValues) async throws -> Void

            @TaskLocal static var isRoot = true

            public var isRecursive: Bool { true }
            public func provideScope(
                for test: Test,
                testCase: Test.Case?,
                performing function: @concurrent () async throws -> Void
            ) async throws {
                try await withDependencies {
                    if Self.isRoot {
                        $0 = DependencyValues()
                    }
                    try await updateValues(&$0)
                } operation: {
                    try await Self.$isRoot.withValue(false) {
                        try await function()
                    }
                }
            }
        }

        extension Trait where Self == _DependenciesTrait {
            public static var dependencies: Self {
                Self { _ in }
            }

            public static func dependency<Value>(
                _ keyPath: any WritableKeyPath<DependencyValues, Value> & Sendable,
                _ value: @autoclosure @escaping @Sendable () throws -> Value
            ) -> Self {
                Self {
                    $0[keyPath: keyPath] = try value()
                }
            }

            public static func dependency<Value: TestDependencyKey>(
                _ value: @autoclosure @escaping @Sendable () throws -> Value
            ) -> Self where Value == Value.Value {
                Self { $0[Value.self] = try value() }
            }

            public static func dependencies(
                _ updateValues: @escaping @Sendable (inout DependencyValues) async throws -> Void
            ) -> Self {
                Self(updateValues: updateValues)
            }
        }
    #else
        @_documentation(visibility: private)
        @frozen public struct _DependenciesTrait: Sendable {
            package let updateValues: @Sendable (inout DependencyValues) throws -> Void

            package init(_ updateValues: @escaping @Sendable (inout DependencyValues) throws -> Void) {
                self.updateValues = updateValues
            }
        }

        extension Trait where Self == _DependenciesTrait {
            public static func dependency<Value>(
                _ keyPath: WritableKeyPath<DependencyValues, Value> & Sendable,
                _ value: @autoclosure @escaping @Sendable () throws -> Value
            ) -> Self {
                Self {
                    $0[keyPath: keyPath] = try value()
                }
            }

            public static func dependency<Value: TestDependencyKey>(
                _ value: @autoclosure @escaping @Sendable () throws -> Value
            ) -> Self where Value == Value.Value {
                Self { $0[Value.self] = try value() }
            }

            public static func dependencies(
                _ updateValues: @escaping @Sendable (inout DependencyValues) -> Void
            ) -> Self {
                Self(updateValues)
            }
        }

        extension _DependenciesTrait: SuiteTrait, TestTrait {
            public var isRecursive: Bool { true }

            public func prepare(for test: Test) async throws {
                try testValuesByTestID.withValue {
                    try self.updateValues(&$0[test.id, default: DependencyValues(context: .test)])
                }
            }
        }
    #endif
#endif
