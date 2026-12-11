#if Foundation
    public import Foundation

    extension DependencyValues {

        public var locale: Locale {
            get { self[LocaleKey.self] }
            set { self[LocaleKey.self] = newValue }
        }

        public var preferredLocales: [Locale] {
            get { self[PreferredLocalesKey.self].preferredLocales }
            set { self[PreferredLocalesKey.self] = PreferredLocales(constantLocales: newValue) }
        }

        private enum LocaleKey: DependencyKey {
            static var liveValue: Locale { .autoupdatingCurrent }
        }

        private enum PreferredLocalesKey: DependencyKey {
            static var liveValue: PreferredLocales {
                PreferredLocales()
            }
        }

        private struct PreferredLocales: Sendable {
            var constantLocales: [Locale]?
            var preferredLocales: [Locale] {
                constantLocales
                    ?? Locale.preferredLanguages.compactMap {
                        Locale(identifier: $0)
                    }
            }
        }
    }
#endif
