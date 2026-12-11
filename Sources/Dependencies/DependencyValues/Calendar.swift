#if Foundation
    public import Foundation

    extension DependencyValues {
        public var calendar: Calendar {
            get { self[CalendarKey.self] }
            set { self[CalendarKey.self] = newValue }
        }

        private enum CalendarKey: DependencyKey {
            static var liveValue: Calendar { .autoupdatingCurrent }
        }
    }
#endif
