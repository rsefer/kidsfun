import Foundation

nonisolated enum WikipediaError: LocalizedError, Equatable {
    case badStatus(Int)
    case noPhotos

    var errorDescription: String? {
        switch self {
        case .badStatus(let code): "Wikipedia answered with status \(code)."
        case .noPhotos: "No photos were found."
        }
    }
}

/// Reads lead photos and article galleries from the English Wikipedia (media hosted on Wikimedia Commons).
nonisolated struct WikipediaClient: Sendable {
    var transport: any HTTPTransport = WikimediaNetworking.makeSession()
    var endpoint = URL(string: "https://en.wikipedia.org/w/api.php")!
    /// Commons categories live on Commons itself; Wikipedia's API only sees its own categories.
    var commonsEndpoint = URL(string: "https://commons.wikimedia.org/w/api.php")!

    static let shared = WikipediaClient()

    /// Largest slide size requested; a standard Wikimedia thumbnail step.
    static let slideWidth = 1280
    static let leadWidth = 800
    /// MediaWiki caps `pageimages` at 50 titles per request.
    static let leadImageBatchSize = 50
    /// MediaWiki caps `imageinfo` with metadata at 50 titles per request.
    static let imageInfoBatchSize = 50
    static let maxCandidates = 100
    /// If fewer photos than this mention the subject, off-topic photos are allowed back in to fill the pool.
    static let minimumRelevantPool = 10

    // MARK: Lead photos

    /// Lead photo URL for each requested article title, following Wikipedia redirects.
    @concurrent
    func leadImages(for titles: [String]) async throws -> [String: URL] {
        let batches = stride(from: 0, to: titles.count, by: Self.leadImageBatchSize).map {
            Array(titles[$0..<min($0 + Self.leadImageBatchSize, titles.count)])
        }
        return try await withThrowingTaskGroup(of: [String: URL].self) { group in
            for batch in batches {
                group.addTask { try await self.leadImageBatch(for: batch) }
            }
            return try await group.reduce(into: [:]) { $0.merge($1) { first, _ in first } }
        }
    }

    private func leadImageBatch(for titles: [String]) async throws -> [String: URL] {
        let response: QueryResponse = try await fetch([
            "prop": "pageimages", "piprop": "thumbnail", "pithumbsize": String(Self.leadWidth),
            "pilimit": "50", "redirects": "1", "titles": titles.joined(separator: "|"),
        ])
        let query = response.query
        let urlsByTitle = Dictionary(
            (query?.pages ?? []).compactMap { page in page.thumbnail.map { (page.title, $0.source) } },
            uniquingKeysWith: { first, _ in first }
        )
        let normalized = Dictionary((query?.normalized ?? []).map { ($0.from, $0.to) }, uniquingKeysWith: { first, _ in first })
        let redirects = Dictionary((query?.redirects ?? []).map { ($0.from, $0.to) }, uniquingKeysWith: { first, _ in first })

        var result: [String: URL] = [:]
        for title in titles {
            let normalizedTitle = normalized[title] ?? title
            let finalTitle = redirects[normalizedTitle] ?? normalizedTitle
            result[title] = urlsByTitle[finalTitle]
        }
        return result
    }

    /// Thumbnail URL for each requested Commons file title ("File:Trexg.jpg").
    @concurrent
    func fileImages(for titles: [String]) async throws -> [String: URL] {
        guard !titles.isEmpty else { return [:] }
        let response: QueryResponse = try await fetch([
            "prop": "imageinfo", "iiprop": "url", "iiurlwidth": String(Self.leadWidth), "titles": titles.joined(separator: "|"),
        ])
        let query = response.query
        let urlsByTitle = Dictionary(
            (query?.pages ?? []).compactMap { page in (page.imageinfo?.first).flatMap { $0.thumburl ?? $0.url }.map { (page.title, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        let normalized = Dictionary((query?.normalized ?? []).map { ($0.from, $0.to) }, uniquingKeysWith: { first, _ in first })
        return Dictionary(uniqueKeysWithValues: titles.compactMap { title in
            urlsByTitle[normalized[title] ?? title].map { (title, $0) }
        })
    }

    // MARK: Slideshow pool

    /// Candidate photos for a subject: every suitable picture from its sources (Commons categories if it has
    /// them, otherwise its articles), in a stable order (so the underlying requests are cacheable).
    /// Callers pick a random subset.
    @concurrent
    func photoPool(for subject: Subject) async throws -> [SubjectPhoto] {
        let fromCategories = !subject.commonsCategories.isEmpty
        let outcomes = await withTaskGroup(of: Result<[String], any Error>.self) { group in
            if fromCategories {
                for category in subject.commonsCategories {
                    group.addTask { await Result { try await self.fileTitles(inCategory: category) } }
                }
            } else {
                for article in subject.articles {
                    group.addTask { await Result { try await self.fileTitles(inArticle: article) } }
                }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        if let failure = outcomes.compactMap({ $0.failure }).first, outcomes.allSatisfy({ $0.failure != nil }) {
            throw failure
        }

        let accepted = outcomes.map { Set((try? $0.get()) ?? []).filter(subject.style.accepts(fileTitle:)).sorted() }
        // Each category gets an equal share of the cap, so a huge one can't crowd out the others.
        let candidates = fromCategories
            ? Array(Set(accepted.flatMap { $0.prefix(Self.maxCandidates / accepted.count) })).sorted()
            : Array(Set(accepted.flatMap { $0 }).sorted().prefix(Self.maxCandidates))
        let batches = stride(from: 0, to: candidates.count, by: Self.imageInfoBatchSize).map {
            Array(candidates[$0..<min($0 + Self.imageInfoBatchSize, candidates.count)])
        }
        let found = try await withThrowingTaskGroup(of: [(photo: SubjectPhoto, isRelevant: Bool)].self) { group in
            for batch in batches {
                group.addTask { try await self.photos(forFileTitles: batch, subject: subject) }
            }
            return try await group.reduce(into: []) { $0 += $1 }
        }
        // Curated categories are on topic by construction; article galleries need the keyword filter.
        let relevant = found.filter(\.isRelevant)
        let chosen = fromCategories || relevant.count < Self.minimumRelevantPool ? found : relevant
        guard !chosen.isEmpty else { throw WikipediaError.noPhotos }
        return chosen.map(\.photo).sorted { $0.id < $1.id }
    }

    /// Titles of every file used on an article ("File:Gorilla 036.jpg", ...).
    private func fileTitles(inArticle article: String) async throws -> [String] {
        let response: QueryResponse = try await fetch([
            "prop": "images", "imlimit": "max", "redirects": "1", "titles": article,
        ])
        return (response.query?.pages ?? []).flatMap { $0.images ?? [] }.map(\.title)
    }

    /// Titles of the files in a Commons category (a missing category is simply empty).
    private func fileTitles(inCategory category: String) async throws -> [String] {
        let response: QueryResponse = try await fetch([
            "list": "categorymembers", "cmtitle": "Category:\(category)", "cmtype": "file", "cmlimit": "500",
        ], endpoint: commonsEndpoint)
        return (response.query?.categorymembers ?? []).map(\.title)
    }

    private func photos(forFileTitles titles: [String], subject: Subject) async throws -> [(photo: SubjectPhoto, isRelevant: Bool)] {
        let response: QueryResponse = try await fetch([
            "prop": "imageinfo",
            "iiprop": "url|size|mime|extmetadata",
            "iiurlwidth": String(Self.slideWidth),
            "iiextmetadatafilter": "ImageDescription|ObjectName|Artist|LicenseShortName",
            "titles": titles.joined(separator: "|"),
        ])
        return (response.query?.pages ?? []).compactMap { page in
            guard let info = page.imageinfo?.first, Self.isSuitable(info, style: subject.style) else { return nil }
            guard let url = info.thumburl ?? info.url else { return nil }
            let metadata = info.extmetadata ?? [:]
            let caption = CaptionFormatter.caption(
                description: metadata["ImageDescription"]?.value,
                objectName: metadata["ObjectName"]?.value ?? page.title.replacing("File:", with: "")
            )
            let photo = SubjectPhoto(
                id: page.title,
                imageURL: url,
                caption: caption,
                credit: CaptionFormatter.credit(
                    artistHTML: metadata["Artist"]?.value,
                    license: metadata["LicenseShortName"]?.value
                ),
                width: info.width ?? 0,
                height: info.height ?? 0
            )
            let searchable = "\(page.title) \(caption)".lowercased()
            return (photo, subject.keywords.contains { searchable.contains($0) })
        }
    }

    // MARK: Filtering

    /// Right kind of image, and big enough to look good full screen.
    static func isSuitable(_ info: QueryResponse.ImageInfo, style: PhotoStyle) -> Bool {
        guard style.accepts(mimeType: info.mime), let width = info.width, let height = info.height else { return false }
        return min(width, height) >= 480 && max(width, height) >= 800
    }

    // MARK: Transport

    private func fetch<Response: Decodable>(_ parameters: [String: String], endpoint: URL? = nil) async throws -> Response {
        var parameters = parameters
        parameters["action"] = "query"
        parameters["format"] = "json"
        parameters["formatversion"] = "2"
        // Lets Wikimedia's CDN and our URLCache keep the response for a day.
        parameters["maxage"] = "86400"
        parameters["smaxage"] = "86400"

        var components = URLComponents(url: endpoint ?? self.endpoint, resolvingAgainstBaseURL: false)!
        // Sorted so identical queries produce identical URLs (and cache keys).
        components.queryItems = parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: components.url!)
        request.setValue(WikimediaNetworking.userAgent, forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as URLError where Self.isOffline(error) {
            // Offline: fall back to whatever the cache still holds, however old.
            var cachedOnly = request
            cachedOnly.cachePolicy = .returnCacheDataDontLoad
            (data, response) = try await transport.send(cachedOnly)
        }
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw WikipediaError.badStatus(http.statusCode)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private static func isOffline(_ error: URLError) -> Bool {
        [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .timedOut, .cannotConnectToHost].contains(error.code)
    }
}

private nonisolated extension Result where Failure == any Error {
    init(catching body: () async throws -> Success) async {
        do { self = .success(try await body()) } catch { self = .failure(error) }
    }

    var failure: Failure? {
        if case .failure(let error) = self { error } else { nil }
    }
}
