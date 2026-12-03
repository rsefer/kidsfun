import Foundation

extension WikipediaClient {
    /// Card photo URL for each subject: its curated lead file if it has one, otherwise its article's lead photo.
    @concurrent
    func leadImages(for subjects: [Subject]) async throws -> [Subject.ID: URL] {
        async let urlsByArticle = leadImages(for: subjects.filter { $0.leadFile == nil }.map(\.leadArticle))
        async let urlsByFile = fileImages(for: subjects.compactMap(\.leadFile))
        let (articleURLs, fileURLs) = try await (urlsByArticle, urlsByFile)
        return Dictionary(uniqueKeysWithValues: subjects.compactMap { subject in
            let url = subject.leadFile.map { fileURLs[$0] } ?? articleURLs[subject.leadArticle]
            return url.map { (subject.id, $0) }
        })
    }

    /// Picture URL games use for each subject that has a curated `gameFile` (the rest use their lead photo).
    @concurrent
    func gameImages(for subjects: [Subject]) async throws -> [Subject.ID: URL] {
        let files = subjects.compactMap(\.gameFile)
        let urls = try await fileImages(for: files)
        return Dictionary(uniqueKeysWithValues: subjects.compactMap { subject in
            subject.gameFile.flatMap { urls[$0] }.map { (subject.id, $0) }
        })
    }
}
