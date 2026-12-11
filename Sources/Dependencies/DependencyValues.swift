import Dependency
import Environment_Dependency
public import Foundation
public import IssueReporting

#if os(Windows)
    import WinSDK
#elseif canImport(Android)
    import Android
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif
#if os(WASI)
    import XCTest
#endif

#if _runtime(_ObjC)
    extension DispatchQueue {
        fileprivate static func mainASAP(execute block: @escaping @Sendable () -> Void) {
            guard pthread_main_np() != 0 else {
                return Self.main.async(execute: block)
            }
            return block()
        }
    }

    final class TestObserver: NSObject {}
#elseif os(WASI)
    final class TestObserver: NSObject, XCTestObservation {
        private let resetCache: @convention(c) () -> Void
        internal init(_ resetCache: @convention(c) () -> Void) {
            self.resetCache = resetCache
        }
        public func testCaseWillStart(_ testCase: XCTestCase) {
            self.resetCache()
        }
    }
#endif

// swift-linter:disable:next unfrozen public type
// REASON: its storage is Dependency.Values of rule.codes, which this module imports internally.
public struct DependencyValues: Sendable {
    public static var _current: DependencyValues {
        _Current().get()
    }
    #if DEBUG
        @TaskLocal static var currentDependency = CurrentDependency()
        @TaskLocal static var isSetting = false
    #endif
    @TaskLocal static var preparationID: Foundation.UUID?
    static var isPreparing: Bool {
        preparationID != nil
    }

    var storage: __Dependency.Values

    @_spi(Internals)
    public var cachedValues: CachedValues {
        get { storage[CachedValues.Key.self] }
        set { storage[CachedValues.Key.self] = newValue }
    }

    init(storage: __Dependency.Values) {
        self.storage = storage
    }

    public init() {
        self.storage = __Dependency.Values()
        self.cachedValues = CachedValues()
        _ = testObserver
    }

    package init(context: DependencyContext) {
        self.init()
        self.context = context
    }

    @_disfavoredOverload
    public subscript<Key: TestDependencyKey>(type: Key.Type) -> Key.Value {
        get { self[type] }
        set { self[type] = newValue }
    }

    public subscript<Key: TestDependencyKey>(
        key: Key.Type,
        fileID fileID: StaticString = #fileID,
        filePath filePath: StaticString = #filePath,
        line line: UInt = #line,
        column column: UInt = #column,
        function function: StaticString = #function
    ) -> Key.Value {
        get {
            guard self.storage.contains(CachedValues.Slot<Key, CachedValues.Scoped>.self)
            else {
                let context =
                    self.storage.mode.map(DependencyContext.init)
                    ?? self.cachedValues.value(
                        for: DependencyContextKey.self,
                        context: defaultContext,
                        fileID: fileID,
                        filePath: filePath,
                        function: function,
                        line: line,
                        column: column
                    )

                switch context {
                case .live, .preview:
                    return self.cachedValues.value(
                        for: Key.self,
                        context: context,
                        fileID: fileID,
                        filePath: filePath,
                        function: function,
                        line: line,
                        column: column
                    )

                case .test:
                    #if DEBUG
                        var currentDependency = Self.currentDependency
                        currentDependency.name = function
                        return Self.$currentDependency.withValue(currentDependency) {
                            cachedValues.value(
                                for: Key.self,
                                context: context,
                                fileID: fileID,
                                filePath: filePath,
                                function: function,
                                line: line,
                                column: column
                            )
                        }
                    #else
                        return self.cachedValues.value(
                            for: Key.self,
                            context: context,
                            fileID: fileID,
                            filePath: filePath,
                            function: function,
                            line: line,
                            column: column
                        )
                    #endif
                }
            }
            return self.storage[CachedValues.Slot<Key, CachedValues.Scoped>.self]
        }
        set {
            guard DependencyValues.isPreparing else {
                self.storage[CachedValues.Slot<Key, CachedValues.Scoped>.self] = newValue
                return
            }
            cachedValues.lock.lock()
            defer { cachedValues.lock.unlock() }
            let cacheKey = CachedValues.CacheKey(id: TypeIdentifier(key), context: context)
            let preparation = cachedValues.cached[cacheKey]?.preparationID
            guard
                (preparation == nil && !cachedValues.keeps(Key.self, cacheKey: cacheKey))
                    || (preparation != nil && preparation == DependencyValues.preparationID)
                    || (context == .preview && preparation == nil)
            else {
                if context != .preview {
                    #if DEBUG
                        reportIssue(
                            {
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
                                    Key.self == Key.Value.self
                                        ? """
                                          Dependency:
                                            \(typeName(Key.Value.self))
                                        """
                                        : """
                                          Key:
                                            \(typeName(Key.self))
                                          Value:
                                            \(typeName(Key.Value.self))
                                        """
                                )
                                var argument: String {
                                    "\(function)" == "subscript(key:)"
                                        ? "\(typeName(Key.self)).self"
                                        : "\\.\(function)"
                                }
                                return """
                                    @Dependency(\(argument)) has already been accessed or prepared.

                                    \(dependencyDescription)

                                    A global dependency can only be prepared a single time and cannot be \
                                    accessed beforehand. Prepare dependencies as early as possible in the \
                                    lifecycle of your application.

                                    To temporarily override a dependency in your application, use \
                                    'withDependencies' to do so in a well-defined scope.
                                    """
                            }(),
                            fileID: DependencyValues.currentDependency.fileID ?? fileID,
                            filePath: DependencyValues.currentDependency.filePath ?? filePath,
                            line: DependencyValues.currentDependency.line ?? line,
                            column: DependencyValues.currentDependency.column ?? column
                        )
                    #endif
                }
                return
            }
            cachedValues.prepare(newValue, for: Key.self, cacheKey: cacheKey)
        }
    }

    public static var live: Self {
        var values = Self()
        values.context = .live
        return values
    }

    public static var preview: Self {
        var values = Self()
        values.context = .preview
        return values
    }

    public static var test: Self {
        var values = Self()
        values.context = .test
        return values
    }

    func merging(_ other: Self) -> Self {
        var values = self
        let cachedValues = cachedValues
        values.storage = storage.merging(other.storage)
        values.cachedValues = cachedValues
        return values
    }

    @_spi(Beta)
    @available(
        *,
        deprecated,
        message: "'resetCache' is no longer necessary for most (unparameterized) '@Test' cases"
    )
    public func resetCache() {
        cachedValues.resetCache()
    }
}

private let testObserver: Void = {
    #if _runtime(_ObjC)
        DispatchQueue.mainASAP {
            guard
                let XCTestObservation = unsafe objc_getProtocol("XCTestObservation"),
                let XCTestObservationCenter = NSClassFromString("XCTestObservationCenter"),
                let XCTestObservationCenter = XCTestObservationCenter as Any as? any NSObjectProtocol,
                let XCTestObservationCenterShared =
                    unsafe XCTestObservationCenter
                    .perform(Selector(("sharedTestObservationCenter")))?
                    .takeUnretainedValue()
            else { return }
            let testCaseWillStartBlock: @convention(block) (AnyObject) -> Void = { _ in
                DependencyValues._current.cachedValues.resetCache()
            }
            let testCaseWillStartImp = unsafe imp_implementationWithBlock(testCaseWillStartBlock)
            unsafe class_addMethod(
                TestObserver.self,
                Selector(("testCaseWillStart:")),
                testCaseWillStartImp,
                nil
            )
            class_addProtocol(TestObserver.self, XCTestObservation)
            _ =
                unsafe XCTestObservationCenterShared
                .perform(Selector(("addTestObserver:")), with: TestObserver())
        }
    #elseif os(WASI)
        if isTesting {
            XCTestObservationCenter.shared.addTestObserver(
                TestObserver {
                    DependencyValues._current.cachedValues.resetCache()
                }
            )
        }
    #else
        typealias RegisterTestObserver = @convention(thin) (@convention(c) () -> Void) -> Void
        var pRegisterTestObserver: RegisterTestObserver? = nil

        #if os(Windows)
            let hModule = LoadLibraryA("DependenciesTestObserver.dll")
            if let hModule,
                let pAddress = GetProcAddress(hModule, "$s24DependenciesTestObserver08registerbC0yyyyXCF")
            {
                pRegisterTestObserver = unsafeBitCast(pAddress, to: RegisterTestObserver.self)
            }
        #else
            let hModule: UnsafeMutableRawPointer? = dlopen("libDependenciesTestObserver.so", RTLD_NOW)
            if let hModule,
                let pAddress = dlsym(hModule, "$s24DependenciesTestObserver08registerbC0yyyyXCF")
            {
                pRegisterTestObserver = unsafeBitCast(pAddress, to: RegisterTestObserver.self)
            }
        #endif
        pRegisterTestObserver?({
            DependencyValues._current.cachedValues.resetCache()
        })
    #endif
}()

#if DEBUG
    struct CurrentDependency {
        var name: StaticString?
        var fileID: StaticString?
        var filePath: StaticString?
        var line: UInt?
        var column: UInt?
    }
#endif

private let defaultContext: DependencyContext = {
    let environment = ProcessInfo.processInfo.environment
    var inferredContext: DependencyContext {
        switch __DependencyContext.detect() {
        case .live: .live
        case .preview: .preview
        case .test: .test
        }
    }

    guard let value = environment["SWIFT_DEPENDENCIES_CONTEXT"]
    else { return inferredContext }

    switch value {
    case "live":
        return .live

    case "preview":
        return .preview

    case "test":
        return .test

    default:
        reportIssue(
            """
            An environment value for SWIFT_DEPENDENCIES_CONTEXT was provided but did not match "live",
            "preview", or "test".

                SWIFT_DEPENDENCIES_CONTEXT = \(value.debugDescription)
            """
        )
        return inferredContext
    }
}()

@_spi(Internals)
public final class CachedValues: @unchecked Sendable {
    @frozen public struct CacheKey: Hashable, Sendable {
        let id: TypeIdentifier
        let context: DependencyContext
        let testIdentifier: TestContext.Testing.Test.ID?
        let root: ObjectIdentifier?

        init(id: TypeIdentifier, context: DependencyContext) {
            self.id = id
            self.context = context
            self.root = CachedValues.bound.map { ObjectIdentifier($0) }
            switch TestContext.current {
            case .swiftTesting(.some(let testing)):
                self.testIdentifier = testing.test.id

            default:
                self.testIdentifier = nil
            }
        }
    }

    enum Key: __Dependency.Key {
        static let liveValue = CachedValues()
    }

    @frozen public struct CachedValue {
        let preparationID: Foundation.UUID?
    }

    enum Scoped {}
    enum Live {}
    enum Preview {}
    enum Test {}

    enum Slot<Key: TestDependencyKey, Context>: __Dependency.Key {
        static var liveValue: Key.Value {
            ((Key.self as? any DependencyKey.Type)?.liveValue as? Key.Value) ?? Key.testValue
        }
        static var previewValue: Key.Value { Key.previewValue }
        static var testValue: Key.Value { Key.testValue }
    }

    @TaskLocal static var own: __DependencyContext.Root?

    static var bound: __DependencyContext.Root? {
        let root = __DependencyContext.root
        return root === __DependencyContext.Root.process || root === own ? nil : root
    }

    public let lock = NSRecursiveLock()
    public var cached = [CacheKey: CachedValue]()
    private var roots = [TestContext.Testing.Test.ID?: __DependencyContext.Root]()
    private var prepared = [ObjectIdentifier: __DependencyContext.Root]()

    public func resetCache() {
        lock.lock()
        defer { lock.unlock() }
        cached = [:]
        prepared = [:]
        let roots = self.roots
        self.roots = [:]
        for root in roots.values {
            root.clear()
        }
    }

    fileprivate func root(for cacheKey: CacheKey) -> __DependencyContext.Root {
        if let bound = CachedValues.bound {
            return bound
        }
        if let root = roots[cacheKey.testIdentifier] {
            return root
        }
        let root = __DependencyContext.Root(mode: defaultContext.mode)
        roots[cacheKey.testIdentifier] = root
        return root
    }

    fileprivate func rooted<R>(_ cacheKey: CacheKey, _ operation: () throws -> R) rethrows -> R {
        let root = root(for: cacheKey)
        guard cacheKey.root == nil else { return try operation() }
        return try __DependencyContext.$root.withValue(root) {
            try CachedValues.$own.withValue(root, operation: operation)
        }
    }

    func keeps<Key: TestDependencyKey>(_ key: Key.Type, cacheKey: CacheKey) -> Bool {
        let root = root(for: cacheKey)
        return switch cacheKey.context {
        case .live: root.keeps(Slot<Key, Live>.self, mode: .live)
        case .preview: root.keeps(Slot<Key, Preview>.self, mode: .preview)
        case .test: root.keeps(Slot<Key, Test>.self, mode: .test)
        }
    }

    func prepare<Key: TestDependencyKey>(_ value: Key.Value, for key: Key.Type, cacheKey: CacheKey) {
        rooted(cacheKey) {
            Dependency::prepareDependencies {
                switch cacheKey.context {
                case .live: $0[Slot<Key, Live>.self] = value
                case .preview: $0[Slot<Key, Preview>.self] = value
                case .test: $0[Slot<Key, Test>.self] = value
                }
            }
        }
        record(cacheKey)
    }

    private func record(_ cacheKey: CacheKey) {
        cached[cacheKey] = CachedValue(preparationID: DependencyValues.preparationID)
        if let bound = CachedValues.bound {
            prepared[ObjectIdentifier(bound)] = bound
        }
    }

    func value<Key: TestDependencyKey>(
        for key: Key.Type,
        context: DependencyContext,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        function: StaticString = #function,
        line: UInt = #line,
        column: UInt = #column
    ) -> Key.Value {
        lock.lock()
        defer { lock.unlock() }

        return withIssueContext(fileID: fileID, filePath: filePath, line: line, column: column) {
            let cacheKey = CacheKey(id: TypeIdentifier(key), context: context)
            #if DEBUG
                if context == .live,
                    !DependencyValues.isSetting,
                    cached[cacheKey]?.preparationID == nil,
                    !(key is any DependencyKey.Type)
                {
                    reportIssue(
                        {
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
                                Key.self == Key.Value.self
                                    ? """
                                      Dependency:
                                        \(typeName(Key.Value.self))
                                    """
                                    : """
                                      Key:
                                        \(typeName(Key.self))
                                      Value:
                                        \(typeName(Key.Value.self))
                                    """
                            )

                            var argument: String {
                                "\(function)" == "subscript(key:)"
                                    ? "\(typeName(Key.self)).self"
                                    : "\\.\(function)"
                            }
                            return """
                                @Dependency(\(argument)) has no live implementation, but was accessed from a live \
                                context.

                                \(dependencyDescription)

                                To fix you can do one of two things:

                                • Conform '\(typeName(Key.self))' to the 'DependencyKey' protocol by providing \
                                a live implementation of your dependency, and make sure that the conformance is \
                                linked with this current application.

                                • Override the implementation of '\(typeName(Key.self))' using \
                                'withDependencies'. This is typically done at the entry point of your \
                                application, but can be done later too.
                                """
                        }(),
                        fileID: DependencyValues.currentDependency.fileID ?? fileID,
                        filePath: DependencyValues.currentDependency.filePath ?? filePath,
                        line: DependencyValues.currentDependency.line ?? line,
                        column: DependencyValues.currentDependency.column ?? column
                    )
                }
            #endif

            var values = __Dependency.Scope.current
            values.mode = context.mode
            let isFirstRead =
                DependencyValues.isPreparing && cached[cacheKey] == nil && !keeps(Key.self, cacheKey: cacheKey)
            let value = rooted(cacheKey) {
                switch context {
                case .live: values[Slot<Key, Live>.self]
                case .preview: values[Slot<Key, Preview>.self]
                case .test: values[Slot<Key, Test>.self]
                }
            }
            if isFirstRead {
                record(cacheKey)
            }
            return value
        }
    }
}

extension DependencyContext {
    var mode: __Dependency.Scope.Mode {
        switch self {
        case .live: .live
        case .preview: .preview
        case .test: .test
        }
    }

    init(_ mode: __Dependency.Scope.Mode) {
        switch mode {
        case .live: self = .live
        case .preview: self = .preview
        case .test: self = .test
        }
    }
}

@usableFromInline
struct TypeIdentifier: Hashable {
    let id: ObjectIdentifier
    #if DEBUG
        let base: Any.Type
    #endif

    init<T>(_ type: T.Type) {
        self.id = ObjectIdentifier(type)
        #if DEBUG
            self.base = type
        #endif
    }

    @usableFromInline
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }

    @usableFromInline
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct _Current: Sendable {
    func get() -> DependencyValues {
        _ = testObserver
        var storage = __Dependency.Scope.current
        storage.mode = __Dependency.Scope.chosen
        return DependencyValues(storage: storage)
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () throws -> R,
        file: String = #fileID,
        line: UInt = #line
    ) rethrows -> R {
        let (root, mode) = valueDuringOperation.binding
        guard let root else {
            return try __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
        return try __DependencyContext.$root.withValue(root) {
            try CachedValues.$own.withValue(root) {
                try __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
            }
        }
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () async throws -> R,
        isolation: isolated (any Actor)? = #isolation,
        file: String = #fileID,
        line: UInt = #line
    ) async rethrows -> R {
        let (root, mode) = valueDuringOperation.binding
        guard let root else {
            return try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
        return try await __DependencyContext.$root.withValue(root) {
            try await CachedValues.$own.withValue(root) {
                try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
            }
        }
    }
}

extension DependencyValues {
    fileprivate var binding: (root: __DependencyContext.Root?, mode: __Dependency.Scope.Mode?) {
        let cachedValues = cachedValues
        cachedValues.lock.lock()
        defer { cachedValues.lock.unlock() }
        let cacheKey = CachedValues.CacheKey(id: TypeIdentifier(DependencyContextKey.self), context: defaultContext)
        let root = cacheKey.root == nil ? cachedValues.root(for: cacheKey) : nil
        if let mode = storage.mode {
            return (root, mode)
        }
        guard __Dependency.Scope.chosen != nil else { return (root, nil) }
        let isRead = cachedValues.cached[cacheKey] != nil || cachedValues.keeps(DependencyContextKey.self, cacheKey: cacheKey)
        let context = isRead ? cachedValues.value(for: DependencyContextKey.self, context: defaultContext) : defaultContext
        return (root, context.mode)
    }
}
