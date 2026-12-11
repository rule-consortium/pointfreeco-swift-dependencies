#if FoundationNetworking && !os(WASI)
    import IssueReporting

    #if canImport(FoundationNetworking)
        public import FoundationNetworking
    #else
        public import Foundation
    #endif

    extension DependencyValues {
        public var urlSession: URLSession {
            get { self[URLSessionKey.self] }
            set { self[URLSessionKey.self] = newValue }
        }

        private enum URLSessionKey: DependencyKey {
            static let liveValue = URLSession.shared
            static var testValue: URLSession {
                let configuration = URLSessionConfiguration.ephemeral
                configuration.protocolClasses = [UnimplementedURLProtocol.self]
                return URLSession(configuration: configuration)
            }
        }
    }

    private final class UnimplementedURLProtocol: URLProtocol {
        override class func canInit(with request: URLRequest) -> Bool {
            reportIssue(#"Unimplemented: @Dependency(\.urlSession)"#)
            return true
        }

        override class func canonicalRequest(for request: URLRequest) -> URLRequest {
            reportIssue(#"Unimplemented: @Dependency(\.urlSession)"#)
            return request
        }

        override func startLoading() {
            reportIssue(#"Unimplemented: @Dependency(\.urlSession)"#)
            struct UnimplementedURLSession: Swift.Error {}
            self.client?.urlProtocol(self, didFailWithError: UnimplementedURLSession())
        }

        override func stopLoading() {
            reportIssue(#"Unimplemented: @Dependency(\.urlSession)"#)
        }
    }
#endif
