#if Foundation
    import ConcurrencyExtras
    public import Foundation

    extension DependencyValues {
        public var uuid: UUIDGenerator {
            get { self[UUIDGeneratorKey.self] }
            set { self[UUIDGeneratorKey.self] = newValue }
        }

        private enum UUIDGeneratorKey: DependencyKey {
            static let liveValue = UUIDGenerator { UUID() }
        }
    }

    @frozen public struct UUIDGenerator: Sendable {
        private let generate: @Sendable () -> UUID

        public init(_ generate: @escaping @Sendable () -> UUID) {
            self.generate = generate
        }
    }

    extension UUID {
        public init(_ intValue: Int) {
            let isNegative = intValue < 0
            let intValue = isNegative ? -intValue : intValue
            let bits = UInt64(intValue)
            func byte(_ shift: UInt64) -> UInt8 { UInt8(truncatingIfNeeded: bits >> shift) }
            self.init(
                uuid: (
                    0, 0, 0, 0, 0, 0, 0, isNegative ? 1 : 0,
                    byte(56), byte(48), byte(40), byte(32), byte(24), byte(16), byte(8), byte(0)
                )
            )
        }
    }

    private struct IncrementingUUIDGenerator: Sendable {
        private let sequence = LockIsolated(0)
    }

    extension UUIDGenerator {

        public static func constant(_ uuid: UUID) -> Self {
            Self { uuid }
        }

        public static var incrementing: Self {
            let generator = IncrementingUUIDGenerator()
            return Self { generator() }
        }

        public func callAsFunction() -> UUID {
            self.generate()
        }
    }

    extension IncrementingUUIDGenerator {

        func callAsFunction() -> UUID {
            sequence.withValue { sequence in
                defer { sequence += 1 }
                return UUID(sequence)
            }
        }
    }
#endif
