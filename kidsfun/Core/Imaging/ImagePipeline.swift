import Foundation
import Kingfisher

/// Configures Kingfisher, which caches every photo on disk (and in memory) so a slideshow
/// shown once replays instantly and works offline until the cache expires.
enum ImagePipeline {
    static let diskCacheLimit: UInt = 500 * 1024 * 1024
    static let memoryCacheLimit = 120 * 1024 * 1024
    static let diskCacheExpiration: StorageExpiration = .days(30)

    static func configure() {
        let cache = ImageCache.default
        cache.diskStorage.config.sizeLimit = diskCacheLimit
        cache.diskStorage.config.expiration = diskCacheExpiration
        cache.memoryStorage.config.totalCostLimit = memoryCacheLimit

        let userAgent = WikimediaNetworking.userAgent
        let identify = AnyModifier { request in
            var request = request
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            return request
        }
        KingfisherManager.shared.defaultOptions += [.requestModifier(identify), .backgroundDecode]
    }

    /// Warms the cache so upcoming slides are ready before they are shown.
    static func prefetch(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        ImagePrefetcher(urls: urls).start()
    }

    /// Bytes of photos saved on disk.
    static func diskCacheSize() async -> Int64 {
        Int64((try? await ImageCache.default.diskStorageSize) ?? 0)
    }

    static func clearCache() async {
        ImageCache.default.clearMemoryCache()
        await withCheckedContinuation { continuation in
            ImageCache.default.clearDiskCache { continuation.resume() }
        }
    }
}
