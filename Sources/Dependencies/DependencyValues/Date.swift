#if Foundation
    public import Foundation

    extension DependencyValues {
        public var date: DateGenerator {
            get { self[DateGeneratorKey.self] }
            set { self[DateGeneratorKey.self] = newValue }
        }

        private enum DateGeneratorKey: DependencyKey {
            static let liveValue = DateGenerator { Date() }
        }
    }

    @frozen public struct DateGenerator: Sendable {
        private var generate: @Sendable () -> Date

        public init(_ generate: @escaping @Sendable () -> Date) {
            self.generate = generate
        }
    }

    extension DateGenerator {

        public static func constant(_ now: Date) -> Self {
            Self { now }
        }

        public var now: Date {
            get { self.generate() }
            set { self.generate = { newValue } }
        }

        public func callAsFunction() -> Date {
            self.generate()
        }
    }
#endif
