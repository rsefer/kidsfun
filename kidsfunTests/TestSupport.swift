import Foundation
@testable import KidsFun

/// Returns canned MediaWiki JSON chosen by the request's query parameters.
nonisolated struct StubTransport: HTTPTransport {
    let handler: @Sendable (URLRequest) throws -> Data

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        let data = try handler(request)
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (data, response)
    }
}

nonisolated extension URLRequest {
    func queryValue(_ name: String) -> String? {
        url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?.first { $0.name == name }?.value
    }
}

/// Collects values from concurrent `@Sendable` closures.
nonisolated final class BatchRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [Int] = []

    func record(_ size: Int) { lock.withLock { recorded.append(size) } }
    var sizes: [Int] { lock.withLock { recorded } }
}

enum Fixtures {
    static func photo(_ id: Int) -> SubjectPhoto {
        SubjectPhoto(
            id: "File:Photo \(id).jpg",
            imageURL: URL(string: "https://upload.wikimedia.org/photo\(id).jpg")!,
            caption: "Photo \(id)", credit: nil, width: 1600, height: 1000
        )
    }
}

/// Deterministic generator for reproducible shuffles.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
