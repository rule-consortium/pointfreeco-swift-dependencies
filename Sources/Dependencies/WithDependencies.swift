import ConcurrencyExtras
import Foundation
import IssueReporting

public func prepareDependencies<R>(
    _ updateValues: (inout DependencyValues) throws -> R
) rethrows -> R {
    try prepareDependencies(preparationID: UUID(), updateValues)
}

func prepareDependencies<R>(
    preparationID: UUID,
    _ updateValues: (inout DependencyValues) throws -> R
) rethrows -> R {
    var dependencies = DependencyValues._current
    #if canImport(SwiftUI)
        if Thread.isPreviewAppEntryPoint {
            dependencies = DependencyValues()
        }
    #endif
    return try DependencyValues.$preparationID.withValue(preparationID) {
        #if DEBUG
            try DependencyValues.$isSetting.withValue(true) {
                try updateValues(&dependencies)
            }
        #else
            try updateValues(&dependencies)
        #endif
    }
}

@discardableResult
public func withDependencies<R>(
    _ updateValuesForOperation: (inout DependencyValues) throws -> Void,
    operation: () throws -> R
) rethrows -> R {
    #if DEBUG
        try DependencyValues.$isSetting.withValue(true) {
            var dependencies = DependencyValues._current
            try updateValuesForOperation(&dependencies)
            return try _Current().withValue(dependencies) {
                try DependencyValues.$isSetting.withValue(false) {
                    let result = try operation()
                    if R.self is AnyClass {
                        dependencyObjects.store(result as AnyObject)
                    }
                    return result
                }
            }
        }
    #else
        var dependencies = DependencyValues._current
        try updateValuesForOperation(&dependencies)
        return try _Current().withValue(dependencies) {
            let result = try operation()
            if R.self is AnyClass {
                dependencyObjects.store(result as AnyObject)
            }
            return result
        }
    #endif
}

#if compiler(>=6)
    @discardableResult
    public func withDependencies<R>(
        isolation: isolated (any Actor)? = #isolation,
        _ updateValuesForOperation: (inout DependencyValues) async throws -> Void,
        operation: () async throws -> R
    ) async rethrows -> R {
        #if DEBUG
            try await DependencyValues.$isSetting.withValue(true) {
                var dependencies = DependencyValues._current
                try await updateValuesForOperation(&dependencies)
                return try await _Current().withValue(dependencies) {
                    try await DependencyValues.$isSetting.withValue(false) {
                        let result = try await operation()
                        if R.self is AnyClass {
                            dependencyObjects.store(result as AnyObject)
                        }
                        return result
                    }
                }
            }
        #else
            var dependencies = DependencyValues._current
            try await updateValuesForOperation(&dependencies)
            return try await _Current().withValue(dependencies) {
                let result = try await operation()
                if R.self is AnyClass {
                    dependencyObjects.store(result as AnyObject)
                }
                return result
            }
        #endif
    }
#else
    @_unsafeInheritExecutor
    @discardableResult
    public func withDependencies<R>(
        _ updateValuesForOperation: (inout DependencyValues) async throws -> Void,
        operation: () async throws -> R
    ) async rethrows -> R {
        #if DEBUG
            try await DependencyValues.$isSetting.withValue(true) {
                var dependencies = DependencyValues._current
                try await updateValuesForOperation(&dependencies)
                return try await _Current().withValue(dependencies) {
                    try await DependencyValues.$isSetting.withValue(false) {
                        let result = try await operation()
                        if R.self is AnyClass {
                            dependencyObjects.store(result as AnyObject)
                        }
                        return result
                    }
                }
            }
        #else
            var dependencies = DependencyValues._current
            try await updateValuesForOperation(&dependencies)
            return try await _Current().withValue(dependencies) {
                let result = try await operation()
                if R.self is AnyClass {
                    dependencyObjects.store(result as AnyObject)
                }
                return result
            }
        #endif
    }
#endif

@discardableResult
public func withDependencies<Model: AnyObject, R>(
    from model: Model,
    _ updateValuesForOperation: (inout DependencyValues) throws -> Void,
    operation: () throws -> R,
    fileID: StaticString = #fileID,
    filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column
) rethrows -> R {
    guard let values = dependencyObjects.values(from: model)
    else {
        reportIssue(
            """
            You are trying to propagate dependencies to a child model from a model with no dependencies. \
            To fix this, the given '\(Model.self)' must be returned from another 'withDependencies' \
            closure, or the class must hold at least one '@Dependency' property.
            """,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
        return try operation()
    }
    return try withDependencies {
        $0 = values.merging(DependencyValues._current)
        try updateValuesForOperation(&$0)
    } operation: {
        let result = try operation()
        if R.self is AnyClass {
            dependencyObjects.store(result as AnyObject)
        }
        return result
    }
}

@discardableResult
public func withDependencies<Model: AnyObject, R>(
    from model: Model,
    operation: () throws -> R,
    fileID: StaticString = #fileID,
    filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column
) rethrows -> R {
    try withDependencies(
        from: model,
        { _ in },
        operation: operation,
        fileID: fileID,
        filePath: filePath,
        line: line,
        column: column
    )
}

#if compiler(>=6)
    @discardableResult
    public func withDependencies<Model: AnyObject, R>(
        from model: Model,
        isolation: (any Actor)? = #isolation,
        _ updateValuesForOperation: (inout DependencyValues) async throws -> Void,
        operation: () async throws -> R,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async rethrows -> R {
        guard let values = dependencyObjects.values(from: model)
        else {
            reportIssue(
                """
                You are trying to propagate dependencies to a child model from a model with no \
                dependencies. To fix this, the given '\(Model.self)' must be returned from another \
                'withDependencies' closure, or the class must hold at least one '@Dependency' property.
                """,
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
            return try await operation()
        }
        return try await withDependencies {
            $0 = values.merging(DependencyValues._current)
            try await updateValuesForOperation(&$0)
        } operation: {
            let result = try await operation()
            if R.self is AnyClass {
                dependencyObjects.store(result as AnyObject)
            }
            return result
        }
    }

    @discardableResult
    public func withDependencies<Model: AnyObject, R>(
        from model: Model,
        isolation: (any Actor)? = #isolation,
        operation: () async throws -> R,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async rethrows -> R {
        try await withDependencies(
            from: model,
            { _ in },
            operation: operation,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }
#else
    @_unsafeInheritExecutor
    @discardableResult
    public func withDependencies<Model: AnyObject, R>(
        from model: Model,
        _ updateValuesForOperation: (inout DependencyValues) async throws -> Void,
        operation: () async throws -> R,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async rethrows -> R {
        guard let values = dependencyObjects.values(from: model)
        else {
            reportIssue(
                """
                You are trying to propagate dependencies to a child model from a model with no \
                dependencies. To fix this, the given '\(Model.self)' must be returned from another \
                'withDependencies' closure, or the class must hold at least one '@Dependency' property.
                """,
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
            return try await operation()
        }
        return try await withDependencies {
            $0 = values.merging(DependencyValues._current)
            try await updateValuesForOperation(&$0)
        } operation: {
            let result = try await operation()
            if R.self is AnyClass {
                dependencyObjects.store(result as AnyObject)
            }
            return result
        }
    }

    @_unsafeInheritExecutor
    @discardableResult
    public func withDependencies<Model: AnyObject, R>(
        from model: Model,
        operation: () async throws -> R,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async rethrows -> R {
        try await withDependencies(
            from: model,
            { _ in },
            operation: operation,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }
#endif

public func withEscapedDependencies<R>(
    _ operation: (DependencyValues.Continuation) throws -> R
) rethrows -> R {
    try operation(DependencyValues.Continuation())
}

public func withEscapedDependencies<R>(
    _ operation: (DependencyValues.Continuation) async throws -> R
) async rethrows -> R {
    try await operation(DependencyValues.Continuation())
}

extension DependencyValues {
    @frozen public struct Continuation: Sendable {
        let dependencies = DependencyValues._current

        public func yield<R>(_ operation: () throws -> R) rethrows -> R {
            try withDependencies {
                $0 = dependencies
            } operation: {
                try operation()
            }
        }

        public func yield<R>(_ operation: () async throws -> R) async rethrows -> R {
            try await withDependencies {
                $0 = dependencies
            } operation: {
                try await operation()
            }
        }
    }
}

private let dependencyObjects = DependencyObjects()

private final class DependencyObjects: Sendable {
    private let storage = LockIsolated<[ObjectIdentifier: DependencyObject]>([:])

    internal init() {}
}

private struct DependencyObject: @unchecked Sendable {
    private weak var object: AnyObject?
    let dependencyValues: DependencyValues
    init(object: AnyObject, dependencyValues: DependencyValues) {
        self.object = object
        self.dependencyValues = dependencyValues
    }
}

extension DependencyObjects {

    func store(_ object: AnyObject) {
        let dependencyObject = DependencyObject(
            object: object,
            dependencyValues: DependencyValues._current
        )
        self.storage.withValue { [id = ObjectIdentifier(object)] storage in
            storage[id] = dependencyObject
            Task {
                self.storage.withValue { storage in
                    for (id, object) in storage where object.isNil {
                        storage.removeValue(forKey: id)
                    }
                }
            }
        }
    }

    func values(from object: AnyObject) -> DependencyValues? {
        Mirror(reflecting: object).children
            .lazy
            .compactMap({ $1 as? any _HasInitialValues })
            .first?
            .initialValues
            ?? self.storage.withValue({ [id = ObjectIdentifier(object)] in
                $0[id]?.dependencyValues
            })
    }
}

extension DependencyObject {
    var isNil: Bool {
        object == nil
    }
}
