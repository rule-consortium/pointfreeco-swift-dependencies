import Dependencies
import DependenciesTestSupport
import Testing

private enum Greeting: DependencyKey {
    static var liveValue: String { "live" }
    static var testValue: String { "test" }
}

private enum Number: TestDependencyKey {
    static var testValue: Int { 7 }
}

extension DependencyValues {
    fileprivate var greeting: String {
        get { self[Greeting.self] }
        set { self[Greeting.self] = newValue }
    }

    fileprivate var number: Int {
        get { self[Number.self] }
        set { self[Number.self] = newValue }
    }
}

private struct Model: Sendable {
    @Dependency(\.greeting) var greeting
    @Dependency(Number.self) var number
}

@Suite
struct `Point-Free names` {
    @Test
    func `withDependencies overrides a value for the model made inside it`() {
        let model = withDependencies {
            $0.greeting = "override"
            $0.number = 3
        } operation: {
            Model()
        }
        #expect(model.greeting == "override")
        #expect(model.number == 3)
    }

    @Test
    func `the context can be set to live`() {
        let greeting = withDependencies {
            $0.context = .live
        } operation: {
            Model().greeting
        }
        #expect(greeting == "live")
    }

    @Test
    func `the context is a DependencyContext`() {
        let context: DependencyContext = withDependencies {
            $0.context = .preview
        } operation: {
            @Dependency(\.context) var context
            return context
        }
        #expect(context == .preview)
    }

    @Test(.dependency(\.greeting, "trait"))
    func `a test trait overrides a value`() {
        #expect(Model().greeting == "trait")
        #expect(Model().number == 7)
    }

    @Test
    func `an escaped scope is entered again later`() {
        let greeting = withDependencies {
            $0.greeting = "escaped"
        } operation: {
            withEscapedDependencies { continuation in
                { continuation.yield { Model().greeting } }
            }
        }
        #expect(greeting() == "escaped")
    }
}
