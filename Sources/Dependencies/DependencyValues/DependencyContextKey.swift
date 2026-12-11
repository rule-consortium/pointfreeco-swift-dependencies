import Dependency

extension DependencyValues {
    public var context: DependencyContext {
        get { storage.mode.map(DependencyContext.init) ?? self[DependencyContextKey.self] }
        set {
            if DependencyValues.isPreparing {
                self[DependencyContextKey.self] = newValue
            } else {
                storage.mode = newValue.mode
            }
        }
    }
}

enum DependencyContextKey: DependencyKey {
}

extension DependencyContextKey {
    static let liveValue = DependencyContext.live
    static let previewValue = DependencyContext.preview
    static let testValue = DependencyContext.test
}
