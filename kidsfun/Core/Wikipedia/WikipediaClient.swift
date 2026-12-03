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

    static let shared = WikipediaClient()

    /// Largest slide size requested; a standard Wikimedia thumbnail step.
    static let slideWidth = 1280
    static let leadWidth = 800
    /// MediaWiki caps `imageinfo` with metadata at 50 titles per request.
    static let imageInfoBatchSize = 50
    static let maxCandidates = 100
    /// If fewer photos than this mention the animal, off-topic photos are allowed back in to fill the pool.
    static let minimumRelevantPool = 10

    // MARK: Lead photos

    /// Lead photo URL for each requested article title, following Wikipedia redirects.
    @concurrent
    func leadImages(for titles: [String]) async throws -> [String: URL] {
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

    // MARK: Slideshow pool

    /// Candidate photos for an animal: every suitable photograph from its articles, in a stable order
    /// (so the underlying requests are cacheable). Callers pick a random subset.
    @concurrent
    func photoPool(for animal: Animal) async throws -> [AnimalPhoto] {
        let outcomes = await withTaskGroup(of: Result<[String], any Error>.self) { group in
            for article in animal.articles {
                group.addTask { await Result { try await self.fileTitles(inArticle: article) } }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        let titles = outcomes.flatMap { (try? $0.get()) ?? [] }
        if titles.isEmpty, let failure = outcomes.compactMap({ $0.failure }).first {
            throw failure
        }

        let candidates = Array(Set(titles).filter(Self.isLikelyPhoto).sorted().prefix(Self.maxCandidates))
        let batches = stride(from: 0, to: candidates.count, by: Self.imageInfoBatchSize).map {
            Array(candidates[$0..<min($0 + Self.imageInfoBatchSize, candidates.count)])
        }
        let found = try await withThrowingTaskGroup(of: [(photo: AnimalPhoto, isRelevant: Bool)].self) { group in
            for batch in batches {
                group.addTask { try await self.photos(forFileTitles: batch, keywords: animal.keywords) }
            }
            return try await group.reduce(into: []) { $0 += $1 }
        }
        let relevant = found.filter(\.isRelevant)
        let chosen = relevant.count >= Self.minimumRelevantPool ? relevant : found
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

    private func photos(forFileTitles titles: [String], keywords: [String]) async throws -> [(photo: AnimalPhoto, isRelevant: Bool)] {
        let response: QueryResponse = try await fetch([
            "prop": "imageinfo",
            "iiprop": "url|size|mime|extmetadata",
            "iiurlwidth": String(Self.slideWidth),
            "iiextmetadatafilter": "ImageDescription|ObjectName|Artist|LicenseShortName",
            "titles": titles.joined(separator: "|"),
        ])
        return (response.query?.pages ?? []).compactMap { page in
            guard let info = page.imageinfo?.first, Self.isSuitable(info) else { return nil }
            guard let url = info.thumburl ?? info.url else { return nil }
            let metadata = info.extmetadata ?? [:]
            let caption = CaptionFormatter.caption(
                description: metadata["ImageDescription"]?.value,
                objectName: metadata["ObjectName"]?.value ?? page.title.replacing("File:", with: "")
            )
            let photo = AnimalPhoto(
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
            return (photo, keywords.contains { searchable.contains($0) })
        }
    }

    // MARK: Filtering

    /// Words that mark non-photographs (maps, diagrams, old prints, icons) in Commons file names.
    private static let blockedNameFragments = [
        "map", "range", "distribution", "distibución", "diagram", "chart", "graph", "skeleton", "skull",
        "fossil", "evolution", "phylogen", "cladogram", "taxonomy", "illustration", "drawing", "engraving",
        "painting", "poster", "stamp", "coin", "logo", "icon", "flag", "symbol", "silhouette", "status",
        "commons", "wiki", "army", "enlist", "plate", "lithograph", "sketch", "cartoon",
        "relief", "sculpture", "statue", "mosaic", "carving", "tapestry", "manuscript", "medieval",
        "assyrian", "ashurbanipal", "heraldry", "emblem", "coat of arms", "bronze", "mural", "fresco",
    ]

    static func isLikelyPhoto(_ fileTitle: String) -> Bool {
        let name = fileTitle.lowercased()
        guard name.hasSuffix(".jpg") || name.hasSuffix(".jpeg") else { return false }
        return !blockedNameFragments.contains { name.contains($0) }
    }

    /// Big enough to look good full screen.
    static func isSuitable(_ info: QueryResponse.ImageInfo) -> Bool {
        guard info.mime == "image/jpeg", let width = info.width, let height = info.height else { return false }
        return min(width, height) >= 480 && max(width, height) >= 800
    }

    // MARK: Transport

    private func fetch<Response: Decodable>(_ parameters: [String: String]) async throws -> Response {
        var parameters = parameters
        parameters["action"] = "query"
        parameters["format"] = "json"
        parameters["formatversion"] = "2"
        // Lets Wikimedia's CDN and our URLCache keep the response for a day.
        parameters["maxage"] = "86400"
        parameters["smaxage"] = "86400"

        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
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
