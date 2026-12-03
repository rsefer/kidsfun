import Foundation

/// The slice of the MediaWiki `action=query` response (formatversion 2) the app reads.
nonisolated struct QueryResponse: Decodable, Sendable {
    let query: Query?

    struct Query: Decodable, Sendable {
        let pages: [Page]?
        let categorymembers: [ImageReference]?
        let normalized: [Mapping]?
        let redirects: [Mapping]?
    }

    struct Mapping: Decodable, Sendable {
        let from: String
        let to: String
    }

    struct Page: Decodable, Sendable {
        let title: String
        let thumbnail: Thumbnail?
        let images: [ImageReference]?
        let imageinfo: [ImageInfo]?
    }

    struct Thumbnail: Decodable, Sendable {
        let source: URL
    }

    struct ImageReference: Decodable, Sendable {
        let title: String
    }

    struct ImageInfo: Decodable, Sendable {
        let url: URL?
        let thumburl: URL?
        let width: Int?
        let height: Int?
        let mime: String?
        let extmetadata: [String: Metadata]?
    }

    /// A Commons metadata field. Values are usually strings, but are decoded leniently.
    struct Metadata: Decodable, Sendable {
        let value: String?

        private enum CodingKeys: String, CodingKey { case value }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            value = try? container.decode(String.self, forKey: .value)
        }
    }
}
