#if Foundation
    public import Foundation

    extension DependencyValues {
        public var timeZone: TimeZone {
            get { self[TimeZoneKey.self] }
            set { self[TimeZoneKey.self] = newValue }
        }

        private enum TimeZoneKey: DependencyKey {
            static var liveValue: TimeZone { .autoupdatingCurrent }
        }
    }
#endif
