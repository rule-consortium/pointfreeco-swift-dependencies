import ConcurrencyExtras
import Foundation

extension DependencyValues {
    public var withRandomNumberGenerator: WithRandomNumberGenerator {
        get { self[WithRandomNumberGeneratorKey.self] }
        set { self[WithRandomNumberGeneratorKey.self] = newValue }
    }

    private enum WithRandomNumberGeneratorKey: DependencyKey {
        static let liveValue = WithRandomNumberGenerator(SystemRandomNumberGenerator())
    }
}

@frozen public struct WithRandomNumberGenerator: Sendable {
    private let generator: LockIsolated<any RandomNumberGenerator & Sendable>

    public init(_ generator: some RandomNumberGenerator & Sendable) {
        self.generator = LockIsolated(generator)
    }
}

extension WithRandomNumberGenerator {

    public func callAsFunction<R: Sendable>(
        _ work: @Sendable (inout any RandomNumberGenerator & Sendable) throws -> R
    ) rethrows -> R {
        try generator.withValue {
            try work(&$0)
        }
    }
}
