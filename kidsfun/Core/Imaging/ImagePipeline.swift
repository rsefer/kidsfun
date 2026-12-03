import Foundation
import Kingfisher

/// Configures Kingfisher, which caches every photo on disk (and in memory) so a slideshow
/// shown once replays instantly and works offline until the cache expires.
enum ImagePipeline {
    /// Disk cache floor: at least this much, however small the device's storage.
    static let minimumDiskCacheLimit: UInt = 500 * 1024 * 1024
    /// ...or this share of the device's total storage, if that is more.
    static let diskCacheStorageShare = 0.01
    static let memoryCacheLimit = 120 * 1024 * 1024
    static let diskCacheExpiration: StorageExpiration = .days(30)

    static func configure() {
        let cache = ImageCache.default
        cache.diskStorage.config.sizeLimit = diskCacheLimit()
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

    /// The larger of 500 MB and 1% of the device's total storage (not free space, so it doesn't shrink as the device fills).
    static func diskCacheLimit(totalStorage: Int64? = totalStorageCapacity()) -> UInt {
        let share = UInt(Double(totalStorage ?? 0) * diskCacheStorageShare)
        return max(minimumDiskCacheLimit, share)
    }

    private static func totalStorageCapacity() -> Int64? {
        let values = try? URL(filePath: NSHomeDirectory()).resourceValues(forKeys: [.volumeTotalCapacityKey])
        return values?.volumeTotalCapacity.map(Int64.init)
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
