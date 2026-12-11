#if CombineSchedulers
    #if canImport(Combine) || canImport(OpenCombineShim)
        public import CombineSchedulers
        public import Foundation

        #if canImport(Combine)
            import Combine
        #else
            public import OpenCombineShim
        #endif

        extension DependencyValues {
            public var mainRunLoop: AnySchedulerOf<RunLoop> {
                get { self[MainRunLoopKey.self] }
                set { self[MainRunLoopKey.self] = newValue }
            }

            private enum MainRunLoopKey: DependencyKey {
                static let liveValue = AnySchedulerOf<RunLoop>.main
                static let testValue = AnySchedulerOf<RunLoop>.unimplemented(#"@Dependency(\.mainRunLoop)"#)
            }
        }
    #endif
#endif
