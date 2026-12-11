public import Dependencies

extension Dependency {
    public init<T>(
        _ keyPath: any KeyPath<DependencyValues, T> & Sendable,
        as type: Value.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) {
        self.init(
            \.[
                keyPath,
                as: HashableType<Value>(
                    fileID: fileID,
                    filePath: filePath,
                    line: line,
                    column: column
                )
            ],
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }

    public init<Key: TestDependencyKey>(
        _ key: Key.Type,
        as type: Value.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) {
        self.init(
            \DependencyValues.[
                key: HashableType<Key>(fileID: fileID, filePath: filePath, line: line, column: column),
                as: HashableType<Value>(fileID: fileID, filePath: filePath, line: line, column: column)
            ],
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }
}

extension DependencyValues {
    fileprivate subscript<Existential, Concrete>(
        keyPath: KeyPath<DependencyValues, Existential>,
        as hashableType: HashableType<Concrete>
    ) -> Concrete {
        let existential = self[keyPath: keyPath]
        guard let value = existential as? Concrete
        else {
            var propertyDescription: String {
                if #available(macOS 13.3, iOS 16.4, watchOS 9.4, tvOS 16.4, *) {
                    String(keyPath.debugDescription.dropFirst(18))
                } else {
                    "/* property name */"
                }
            }
            fatalError(
                """
                Could not cast '\(type(of: existential as Any))' to '\(Concrete.self)'. Make sure to \
                override the dependency in your test or suite traits:

                  @Suite(
                    .dependencies {
                      $0.\(propertyDescription) = \(Concrete.self)(/* ... */)
                    }
                  )
                """
            )
        }
        return value
    }

    fileprivate subscript<Key: TestDependencyKey, Concrete>(
        key key: HashableType<Key>,
        as _: HashableType<Concrete>
    ) -> Concrete {
        let existential = self[Key.self]
        guard let value = existential as? Concrete
        else {
            fatalError(
                """
                Could not cast '\(type(of: existential as Any))' to '\(Concrete.self)'. Make sure to \
                override the dependency in your test or suite traits:

                  @Suite(
                    .dependencies {
                      $0.[\(Key.self).self] = \(Concrete.self)(/* ... */)
                    }
                  )
                """
            )
        }
        return value
    }
}
