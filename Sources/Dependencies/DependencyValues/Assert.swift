import IssueReporting

extension DependencyValues {
    public var assert: any AssertionEffect {
        self[AssertKey.self]
    }

    public var assertionFailure: any AssertionFailureEffect {
        AssertionFailure(base: self.assert)
    }

    public var precondition: any AssertionEffect {
        self[PreconditionKey.self]
    }
}

public protocol AssertionEffect: Sendable {
    func callAsFunction(
        _ condition: @autoclosure () -> Bool,
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    )
}

extension AssertionEffect {
    @_disfavoredOverload
    @_transparent
    public func callAsFunction(
        _ condition: @autoclosure () -> Bool,
        _ message: @autoclosure () -> String = "",
        file: StaticString = #file,
        line: UInt = #line
    ) {
        self.callAsFunction(condition(), message(), file: file, line: line)
    }
}

private struct LiveAssertionEffect: AssertionEffect {
}

private struct LivePreconditionEffect: AssertionEffect {
}

private struct TestAssertionEffect: AssertionEffect {
}

public protocol AssertionFailureEffect: Sendable {
    func callAsFunction(
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    )
}

extension AssertionFailureEffect {
    @_disfavoredOverload
    @_transparent
    public func callAsFunction(
        _ message: @autoclosure () -> String = "",
        file: StaticString = #file,
        line: UInt = #line
    ) {
        self.callAsFunction(message(), file: file, line: line)
    }
}

private struct AssertionFailure: AssertionFailureEffect {
    let base: any AssertionEffect
}

private enum AssertKey: DependencyKey {
}

private enum PreconditionKey: DependencyKey {
}

extension LiveAssertionEffect {
    @_transparent
    func callAsFunction(
        _ condition: @autoclosure () -> Bool,
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    ) {
        Swift.assert(condition(), message(), file: file, line: line)
    }
}

extension LivePreconditionEffect {
    @_transparent
    func callAsFunction(
        _ condition: @autoclosure () -> Bool,
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    ) {
        Swift.precondition(condition(), message(), file: file, line: line)
    }
}

extension TestAssertionEffect {
    @_transparent
    func callAsFunction(
        _ condition: @autoclosure () -> Bool,
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    ) {
        guard condition() else {
            reportIssue(message(), fileID: file, filePath: file, line: line, column: 1)
            return
        }
    }
}

extension AssertionFailure {

    @_transparent
    func callAsFunction(
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    ) {
        self.base(false, message(), file: file, line: line)
    }
}

extension AssertKey {
    public static let liveValue: any AssertionEffect = LiveAssertionEffect()
    public static let testValue: any AssertionEffect = TestAssertionEffect()
}

extension PreconditionKey {
    public static let liveValue: any AssertionEffect = LivePreconditionEffect()
    public static let testValue: any AssertionEffect = TestAssertionEffect()
}
