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
// WASI does not support dynamic linking
#if os(WASI)
    import XCTest
#endif

#if _runtime(_ObjC)
    extension DispatchQueue {
        fileprivate static func mainASAP(execute block: @escaping @Sendable () -> Void) {
            guard Thread.isMainThread else {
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

/// A collection of dependencies that is globally available.
///
/// To access a particular dependency from the collection you use the ``Dependency`` property
/// wrapper:
///
/// ```swift
/// @Dependency(\.date) var date
/// // ...
/// let now = date.now
/// ```
///
/// To change a dependency for a well-defined scope you can use the
/// ``withDependencies(_:operation:)-4uz6m`` method:
///
/// ```swift
/// @Dependency(\.date) var date
/// let now = date.now
///
/// withDependencies {
///   $0.date.now = Date(timeIntervalSinceReferenceDate: 1234567890)
/// } operation: {
///   @Dependency(\.date.now) var now: Date
///   now.timeIntervalSinceReferenceDate  // 1234567890
/// }
/// ```
///
/// The dependencies will be changed for the lifetime of the `operation` scope, which can be
/// synchronous or asynchronous.
///
/// > Note: In general, the dependency remains changed only for the duration of the `operation`
/// > scope, and in particular if you capture the dependency in an escaping closure its changed
/// > value will not propagate. There are exceptions though, because the collection of dependencies
/// > held inside ``DependencyValues`` is a `@TaskLocal`. This means if you escape the `operation`
/// > closure with a `Task`, the dependency change will propagate:
/// >
/// > ```
/// > withDependencies {
/// >   $0.date.now = Date(timeIntervalSinceReferenceDate: 1234567890)
/// > } operation: {
/// >   @Dependency(\.date.now) var now: Date
/// >   now.timeIntervalSinceReferenceDate  // 1234567890
/// >   Task {
/// >     now.timeIntervalSinceReferenceDate  // 1234567890
/// >   }
/// > }
/// > ```
/// >
/// > Read the article <doc:Lifetimes> for more information.
///
/// To register a dependency inside ``DependencyValues``, you first create a type to conform to the
/// ``DependencyKey`` protocol in order to specify the ``DependencyKey/liveValue`` to use for the
/// dependency when run in simulators and on devices. It can even be private:
///
/// ```swift
/// private enum MyValueKey: DependencyKey {
///   static let liveValue = 42
/// }
/// ```
///
/// And then extend ``DependencyValues`` with a computed property that uses the key to read and
/// write to ``DependencyValues``:
///
/// ```swift
/// extension DependencyValues {
///   var myValue: Int {
///     get { self[MyValueKey.self] }
///     set { self[MyValueKey.self] = newValue }
///   }
/// }
/// ```
///
/// With those steps done you can access the dependency using the ``Dependency`` property wrapper:
///
/// ```swift
/// @Dependency(\.myValue) var myValue
/// myValue  // 42
/// ```
///
/// Read the article <doc:RegisteringDependencies> for more information.
public struct DependencyValues: Sendable {
    /// The values in scope: those of `Dependency.Scope` in rule.codes.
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

    /// The overrides, as values of rule.codes' `Dependency`. The object that holds the roots travels with them.
    /// Their mode is the context that a scope or a caller set, and `nil` when none did.
    var storage: __Dependency.Values

    @_spi(Internals)
    public var cachedValues: CachedValues {
        get { storage[CachedValues.Key.self] }
        set { storage[CachedValues.Key.self] = newValue }
    }

    init(storage: __Dependency.Values) {
        self.storage = storage
    }

    /// Creates a dependency values instance.
    ///
    /// You don't typically create an instance of ``DependencyValues`` directly. Doing so would
    /// provide access only to default values. Instead, you rely on the dependency values' instance
    /// that the library manages for you when you use the ``Dependency`` property wrapper.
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

    /// Accesses the dependency value associated with a custom key.
    ///
    /// This subscript is typically only used when adding a computed property to ``DependencyValues``
    /// for registering custom dependencies:
    ///
    /// ```swift
    /// private struct MyDependencyKey: DependencyKey {
    ///   static let testValue = "Default value"
    /// }
    ///
    /// extension DependencyValues {
    ///   var myCustomValue: String {
    ///     get { self[MyDependencyKey.self] }
    ///     set { self[MyDependencyKey.self] = newValue }
    ///   }
    /// }
    /// ```
    ///
    /// You use custom dependency values the same way you use system-provided values, setting a value
    /// with ``withDependencies(_:operation:)-4uz6m``, and reading values with the ``Dependency``
    /// property wrapper.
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
                            self.cachedValues.value(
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
            // Point-Free's rule: a dependency is prepared once, and not after it was read. The root says whether it
            // was read; `cached` says which preparation set it.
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

    /// A collection of "live" dependencies.
    ///
    /// A useful starting point for working with live dependencies.
    ///
    /// For example, if you want to write a test that exercises your application's live dependencies
    /// (rather than its test dependencies, which is the default), you can override the test's
    /// dependencies with a live value:
    ///
    /// ```swift
    /// func testLiveDependencies() {
    ///   withDependencies { $0 = .live } operation: {
    ///     // Make assertions using live dependencies...
    ///   }
    /// }
    /// ```
    public static var live: Self {
        var values = Self()
        values.context = .live
        return values
    }

    /// A collection of "preview" dependencies.
    public static var preview: Self {
        var values = Self()
        values.context = .preview
        return values
    }

    /// A collection of "test" dependencies.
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

/// Registers, once, the observer that resets the cache when an XCTest case starts.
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
    public struct CacheKey: Hashable, Sendable {
        let id: TypeIdentifier
        let context: DependencyContext
        let testIdentifier: TestContext.Testing.Test.ID?
        /// A root that rule.codes' code bound around this read, such as the root of its `.dependencies` trait.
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

    /// The key of rule.codes' `Dependency` under which a `DependencyValues` holds its cache.
    enum Key: __Dependency.Key {
        static let liveValue = CachedValues()
    }

    public struct CachedValue {
        let preparationID: Foundation.UUID?
    }

    enum Scoped {}
    enum Live {}
    enum Preview {}
    enum Test {}

    /// A key of rule.codes' `Dependency` for a Point-Free key. With `Scoped` it holds the value a scope set. With a
    /// context it holds the prepared value or the default in that context: the root keeps what its witness gives,
    /// so Point-Free's default is evaluated once for each root.
    enum Slot<Key: TestDependencyKey, Context>: __Dependency.Key {
        static var liveValue: Key.Value {
            ((Key.self as? any DependencyKey.Type)?.liveValue as? Key.Value) ?? Key.testValue
        }
        static var previewValue: Key.Value { Key.previewValue }
        static var testValue: Key.Value { Key.testValue }
    }

    /// The root this cache bound for a read or a scope. A root in use that is neither this one nor the root of the
    /// process was bound by rule.codes' code.
    @TaskLocal static var own: __DependencyContext.Root?

    /// The root that rule.codes' code bound, if any: Point-Free-style code inside it reads and prepares there.
    static var bound: __DependencyContext.Root? {
        let root = __DependencyContext.root
        return root === __DependencyContext.Root.process || root === own ? nil : root
    }

    public let lock = NSRecursiveLock()
    /// Which preparation set a dependency. A root says whether a dependency was read.
    public var cached = [CacheKey: CachedValue]()
    private var roots = [TestContext.Testing.Test.ID?: __DependencyContext.Root]()
    /// The roots of rule.codes' code that hold a value this cache prepared, kept alive for `cached`.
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

    /// Runs the operation with the root in use for rule.codes' `Dependency`.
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

            // The default is evaluated in the scope of its reader, as Point-Free's is: a default that reads another
            // dependency reads the reader's override of it.
            var values = __Dependency.Scope.current
            values.mode = context.mode
            // A default that is first read during a preparation belongs to it, so the same preparation may still
            // set the dependency.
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

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

/// The scope of `DependencyValues._current`: `Dependency.Scope` in rule.codes. `withValue` has the shape of
/// `TaskLocal.withValue`, which Point-Free's code calls on `$_current`.
struct _Current: Sendable {
    func get() -> DependencyValues {
        _ = testObserver
        // The mode of the values is the mode a scope chose, and `nil` where none did: the context is then the
        // prepared or the detected one.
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
    /// What a scope of these values binds for rule.codes' code: the cache's root, unless rule.codes' code bound one,
    /// and the context that was set. Where no context was set the mode stays the root's, which is the detected one.
    fileprivate var binding: (root: __DependencyContext.Root?, mode: __Dependency.Scope.Mode?) {
        let cachedValues = cachedValues
        cachedValues.lock.lock()
        defer { cachedValues.lock.unlock() }
        let cacheKey = CachedValues.CacheKey(id: TypeIdentifier(DependencyContextKey.self), context: defaultContext)
        let root = cacheKey.root == nil ? cachedValues.root(for: cacheKey) : nil
        if let mode = storage.mode {
            return (root, mode)
        }
        // Values without a context inside a scope that chose one, such as `$0 = DependencyValues()`: the context is
        // the default again, so the scope must choose it.
        guard __Dependency.Scope.chosen != nil else { return (root, nil) }
        let isRead = cachedValues.cached[cacheKey] != nil || cachedValues.keeps(DependencyContextKey.self, cacheKey: cacheKey)
        let context = isRead ? cachedValues.value(for: DependencyContextKey.self, context: defaultContext) : defaultContext
        return (root, context.mode)
    }
}
