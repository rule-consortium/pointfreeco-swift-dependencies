#if canImport(SwiftUI)
    public import SwiftUI
#endif

@propertyWrapper
@frozen public struct Dependency<Value>: _HasInitialValues {
    let initialValues: DependencyValues = DependencyValues._current
    private var installValues: DependencyValues?
    #if canImport(SwiftUI)
        @Environment(\.dependencies) private var environmentValues
    #endif

    private let keyPath: any SendableKeyPath<DependencyValues, Value>
    private let filePath: StaticString
    private let fileID: StaticString
    private let line: UInt
    private let column: UInt

    public init(
        _ keyPath: any KeyPath<DependencyValues, Value> & Sendable,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) {
        self.keyPath = keyPath
        self.filePath = filePath
        self.fileID = fileID
        self.line = line
        self.column = column
    }

    public init<Key: TestDependencyKey>(
        _ key: Key.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) where Key.Value == Value {
        self.init(
            \DependencyValues.[
                key: HashableType<Key>(fileID: fileID, filePath: filePath, line: line, column: column)
            ],
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }

    public var wrappedValue: Value {
        guard let installValues else {
            #if DEBUG
                var currentDependency = DependencyValues.currentDependency
                currentDependency.fileID = fileID
                currentDependency.filePath = filePath
                currentDependency.line = line
                currentDependency.column = column
                return DependencyValues.$currentDependency.withValue(currentDependency) {
                    let dependencies = initialValues.merging(DependencyValues._current)
                    return _Current().withValue(dependencies) {
                        DependencyValues._current[keyPath: keyPath]
                    }
                }
            #else
                let dependencies = initialValues.merging(DependencyValues._current)
                return _Current().withValue(dependencies) {
                    DependencyValues._current[keyPath: keyPath]
                }
            #endif
        }
        return initialValues.merging(installValues)[keyPath: keyPath]
    }
}

#if compiler(>=6)
    extension Dependency: Sendable {}
#else
    extension Dependency: @unchecked Sendable {}
#endif

#if canImport(SwiftUI)
    extension Dependency: DynamicProperty {
        public mutating func update() {
            install(environmentValues)
        }
    }

    extension EnvironmentValues {
        public var dependencies: DependencyValues {
            get { self[DependencyValuesKey.self] }
            set { self[DependencyValuesKey.self] = newValue }
        }
    }

    @available(iOS 14, macOS 11, tvOS 14, watchOS 7, *)
    extension Scene {
        public func dependency<V>(
            _ keyPath: WritableKeyPath<DependencyValues, V>,
            _ value: V
        ) -> some Scene {
            environment((\.dependencies as WritableKeyPath).appending(path: keyPath), value)
        }

        public func dependency<V: DependencyKey<V>>(
            _ value: V,
            fileID: StaticString = #fileID,
            filePath: StaticString = #filePath,
            line: UInt = #line,
            column: UInt = #column
        ) -> some Scene {
            environment(
                \.dependencies[
                    key: HashableType<V>(fileID: fileID, filePath: filePath, line: line, column: column)
                ],
                value
            )
        }
    }

    extension View {
        public func dependency<V>(
            _ keyPath: WritableKeyPath<DependencyValues, V>,
            _ value: V
        ) -> some View {
            environment((\.dependencies as WritableKeyPath).appending(path: keyPath), value)
        }

        public func dependency<V: DependencyKey<V>>(
            _ value: V,
            fileID: StaticString = #fileID,
            filePath: StaticString = #filePath,
            line: UInt = #line,
            column: UInt = #column
        ) -> some View {
            environment(
                \.dependencies[
                    key: HashableType<V>(fileID: fileID, filePath: filePath, line: line, column: column)
                ],
                value
            )
        }
    }

    private enum DependencyValuesKey: EnvironmentKey {
    }

    extension DependencyValuesKey {
        static var defaultValue: DependencyValues { DependencyValues._current }
    }
#endif

package struct HashableType<T>: Hashable, Sendable {
    package let fileID: StaticString
    package let filePath: StaticString
    package let line: UInt
    package let column: UInt
    package init(fileID: StaticString, filePath: StaticString, line: UInt, column: UInt) {
        self.fileID = fileID
        self.filePath = filePath
        self.line = line
        self.column = column
    }
}

extension DependencyValues {
    fileprivate subscript<Key: TestDependencyKey>(key key: HashableType<Key>) -> Key.Value {
        get {
            self[
                Key.self,
                fileID: key.fileID,
                filePath: key.filePath,
                line: key.line,
                column: key.column
            ]
        }
        set {
            self[
                Key.self,
                fileID: key.fileID,
                filePath: key.filePath,
                line: key.line,
                column: key.column
            ] = newValue
        }
    }
}

protocol _HasInitialValues {
    var initialValues: DependencyValues { get }
}

extension Dependency {

    @_spi(DependencyInstallation)
    public mutating func install(_ values: DependencyValues) {
        installValues = values
    }
}

extension HashableType {
    package static func == (lhs: Self, rhs: Self) -> Bool {
        true
    }
    package func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(T.self))
    }
}
