import Foundation

/// The seam between the Wikipedia client and the network, so tests can supply canned responses.
nonisolated protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPTransport {
    nonisolated func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request)
    }
}

nonisolated enum WikimediaNetworking {
    /// Wikimedia asks automated clients to identify themselves.
    static let userAgent = "SeferKidsFun/1.0 (family photo slideshow app)"

    /// API responses are cached on disk (Wikipedia's `maxage` hints make them cacheable for a day),
    /// so subject cards and repeat slideshows load instantly and keep working offline.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.httpAdditionalHeaders = ["User-Agent": userAgent]
        configuration.urlCache = URLCache(
            memoryCapacity: 8 * 1024 * 1024,
            diskCapacity: 64 * 1024 * 1024,
            directory: URL.cachesDirectory.appending(path: "WikipediaAPI", directoryHint: .isDirectory)
        )
        configuration.requestCachePolicy = .useProtocolCachePolicy
        configuration.waitsForConnectivity = true
        return URLSession(configuration: configuration)
    }
}
