#if CombineSchedulers
    #if canImport(Combine) || canImport(OpenCombineShim)
        public import CombineSchedulers
        public import Dispatch
        import Foundation

        #if canImport(Combine)
            import Combine
        #else
            public import OpenCombineShim
        #endif

        extension DependencyValues {
            public var mainQueue: AnySchedulerOf<DispatchQueue> {
                get { self[MainQueueKey.self] }
                set { self[MainQueueKey.self] = newValue }
            }

            private enum MainQueueKey: DependencyKey {
                static let liveValue = AnySchedulerOf<DispatchQueue>.main
                static let testValue = AnySchedulerOf<DispatchQueue>
                    .unimplemented(#"@Dependency(\.mainQueue)"#)
            }
        }
    #endif
#endif
