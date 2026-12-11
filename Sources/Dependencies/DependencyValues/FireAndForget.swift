import IssueReporting

extension DependencyValues {
    public var fireAndForget: FireAndForget {
        self[FireAndForgetKey.self]
    }
}

@frozen public struct FireAndForget: Sendable {
    public let operation: @Sendable (String?, TaskPriority?, @Sendable @escaping () async throws -> Void) async -> Void
}

private enum FireAndForgetKey: DependencyKey {
}

extension FireAndForget {

    public func callAsFunction(
        name: String? = nil,
        priority: TaskPriority? = nil,
        @_inheritActorContext _ operation: @Sendable @escaping () async throws -> Void
    ) async {
        await self.operation(name, priority) { try await operation() }
    }
}

extension FireAndForgetKey {
    public static let liveValue = FireAndForget { name, priority, operation in
        #if compiler(>=6.2)
            _ = Task(name: name, priority: priority) { try await operation() }
        #else
            _ = Task(priority: priority) { try await operation() }
        #endif
    }
    public static let testValue = FireAndForget { name, priority, operation in
        #if compiler(>=6.2)
            await Task(name: name, priority: priority) {
                await withErrorReporting { try await operation() }
            }
            .value
        #else
            await Task(priority: priority) {
                await withErrorReporting { try await operation() }
            }
            .value
        #endif
    }
}
