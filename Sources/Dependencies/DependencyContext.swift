@frozen public enum DependencyContext: Sendable {
    case live

    case preview

    case test
}
