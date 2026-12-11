import IssueReporting

public protocol TestDependencyKey<Value> {
    associatedtype Value: Sendable = Self

    static var previewValue: Value { get }

    static var testValue: Value { get }
}

extension TestDependencyKey {
    public static var previewValue: Value { Self.testValue }
}

extension TestDependencyKey {
    public static var shouldReportUnimplemented: Bool {
        #if DEBUG
            return !DependencyValues.isSetting
        #else
            return false
        #endif
    }
}
