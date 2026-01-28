//
//  MetadataCache.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Cache Entry
struct CacheEntry<T: Codable>: Codable {
    let data: T
    let timestamp: Date
    let version: String
    
    var isExpired: Bool {
        let age = Date().timeIntervalSince(timestamp)
        return age > 3600 // 1 hour cache TTL
    }
    
    var isValid: Bool {
        return !isExpired && version == getAppVersion()
    }
}

// MARK: - App Metadata Cache
class MetadataCache {
    static let shared = MetadataCache()
    
    private let cacheURL: URL
    private let memoryCache = NSCache<NSString, CacheEntry<Any>>()
    private let queue = DispatchQueue(label: "com.macsf.metadatacache", qos: .utility)
    
    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.cacheURL = documentsPath.appendingPathComponent("MacSF").appendingPathComponent("metadata_cache")
        
        setupMemoryCache()
        createCacheDirectory()
    }
    
    private func setupMemoryCache() {
        memoryCache.countLimit = 1000
        memoryCache.totalCostLimit = 50 * 1024 * 1024 // 50MB
    }
    
    private func createCacheDirectory() {
        queue.async {
            do {
                try FileManager.default.createDirectory(at: self.cacheURL, withIntermediateDirectories: true)
            } catch {
                LogError("Failed to create cache directory", error: error)
            }
        }
    }
    
    // MARK: - Cache Operations
    func store<T: Codable>(_ data: T, forKey key: String) {
        let entry = CacheEntry(data: data, timestamp: Date(), version: getAppVersion())
        
        // Store in memory cache
        memoryCache.setObject(entry as CacheEntry<Any>, forKey: key as NSString)
        
        // Store in disk cache asynchronously
        queue.async {
            self.storeToDisk(entry, forKey: key)
        }
    }
    
    func retrieve<T: Codable>(_ type: T.Type, forKey key: String) -> T? {
        // Try memory cache first
        if let memoryEntry = memoryCache.object(forKey: key as NSString) {
            if memoryEntry.isValid {
                return memoryEntry.data as? T
            } else {
                memoryCache.removeObject(forKey: key as NSString)
            }
        }
        
        // Try disk cache
        return retrieveFromDisk(type, forKey: key)
    }
    
    func remove(forKey key: String) {
        memoryCache.removeObject(forKey: key as NSString)
        
        queue.async {
            let fileURL = self.cacheURL.appendingPathComponent(key)
            do {
                try FileManager.default.removeItem(at: fileURL)
            } catch {
                LogError("Failed to remove cache item", error: error)
            }
        }
    }
    
    func clearCache() {
        memoryCache.removeAllObjects()
        
        queue.async {
            do {
                try FileManager.default.removeItem(at: self.cacheURL)
                try FileManager.default.createDirectory(at: self.cacheURL, withIntermediateDirectories: true)
                LogInfo("Cache cleared successfully")
            } catch {
                LogError("Failed to clear cache", error: error)
            }
        }
    }
    
    // MARK: - Disk Cache Operations
    private func storeToDisk<T: Codable>(_ entry: CacheEntry<T>, forKey key: String) {
        let fileURL = cacheURL.appendingPathComponent(key)
        
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(entry)
            try data.write(to: fileURL)
        } catch {
            LogError("Failed to store cache item to disk", error: error)
        }
    }
    
    private func retrieveFromDisk<T: Codable>(_ type: T.Type, forKey key: String) -> T? {
        let fileURL = cacheURL.appendingPathComponent(key)
        
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let entry = try decoder.decode(CacheEntry<T>.self, from: data)
            
            if entry.isValid {
                // Store in memory cache for faster access
                memoryCache.setObject(entry as CacheEntry<Any>, forKey: key as NSString)
                return entry.data
            } else {
                // Remove expired entry
                try FileManager.default.removeItem(at: fileURL)
            }
        } catch {
            LogDebug("Failed to retrieve cache item from disk: \(key)")
        }
        
        return nil
    }
    
    // MARK: - Cache Maintenance
    func performMaintenance() {
        queue.async {
            self.cleanupExpiredEntries()
            self.enforceCacheSizeLimit()
        }
    }
    
    private func cleanupExpiredEntries() {
        do {
            let cacheFiles = try FileManager.default.contentsOfDirectory(at: cacheURL, includingPropertiesForKeys: [.contentModificationDateKey])
            
            for fileURL in cacheFiles {
                let resourceValues = try fileURL.resourceValues(forKeys: [.contentModificationDateKey])
                if let modificationDate = resourceValues.contentModificationDate {
                    let age = Date().timeIntervalSince(modificationDate)
                    if age > 3600 { // 1 hour
                        try FileManager.default.removeItem(at: fileURL)
                        LogDebug("Removed expired cache entry: \(fileURL.lastPathComponent)")
                    }
                }
            }
        } catch {
            LogError("Failed to cleanup expired cache entries", error: error)
        }
    }
    
    private func enforceCacheSizeLimit() {
        do {
            let cacheFiles = try FileManager.default.contentsOfDirectory(at: cacheURL, includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey])
            
            let totalSize = cacheFiles.compactMap { try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize }.reduce(0, +)
            let maxSize = 100 * 1024 * 1024 // 100MB
            
            if totalSize > maxSize {
                // Sort by modification date (oldest first)
                let sortedFiles = cacheFiles.sorted { url1, url2 in
                    let date1 = (try? url1.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                    let date2 = (try? url2.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                    return date1 < date2
                }
                
                var currentSize = totalSize
                for fileURL in sortedFiles {
                    if currentSize <= maxSize / 2 { // Reduce to 50% of max size
                        break
                    }
                    
                    let fileSize = (try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                    try FileManager.default.removeItem(at: fileURL)
                    currentSize -= fileSize
                    LogDebug("Removed cache entry to enforce size limit: \(fileURL.lastPathComponent)")
                }
            }
        } catch {
            LogError("Failed to enforce cache size limit", error: error)
        }
    }
    
    // MARK: - Cache Statistics
    func getCacheStatistics() -> CacheStatistics {
        var memoryCount = 0
        var memorySize = 0
        var diskCount = 0
        var diskSize = 0
        
        // Memory cache statistics
        // Note: NSCache doesn't provide direct access to all entries, so we estimate
        memoryCount = memoryCache.countLimit
        
        // Disk cache statistics
        do {
            let cacheFiles = try FileManager.default.contentsOfDirectory(at: cacheURL, includingPropertiesForKeys: [.fileSizeKey])
            diskCount = cacheFiles.count
            diskSize = cacheFiles.compactMap { try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize }.reduce(0, +)
        } catch {
            LogError("Failed to get cache statistics", error: error)
        }
        
        return CacheStatistics(
            memoryEntries: memoryCount,
            memorySize: memorySize,
            diskEntries: diskCount,
            diskSize: diskSize
        )
    }
}

// MARK: - Cache Statistics
struct CacheStatistics {
    let memoryEntries: Int
    let memorySize: Int
    let diskEntries: Int
    let diskSize: Int
    
    var totalSize: String {
        let total = memorySize + diskSize
        return ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)
    }
    
    var diskSizeFormatted: String {
        return ByteCountFormatter.string(fromByteCount: Int64(diskSize), countStyle: .file)
    }
}

// MARK: - Cache Keys
enum CacheKey {
    static let appMetadata = "app_metadata"
    static let bundleInfo = "bundle_info"
    static let fileSearchResults = "file_search_results"
    static let homebrewPackages = "homebrew_packages"
    static let updateInfo = "update_info"
    
    static func appMetadata(for path: String) -> String {
        return "\(appMetadata)_\(path.hash)"
    }
    
    static func bundleInfo(for path: String) -> String {
        return "\(bundleInfo)_\(path.hash)"
    }
    
    static func fileSearchResults(for query: String) -> String {
        return "\(fileSearchResults)_\(query.hash)"
    }
    
    static func homebrewPackages(for type: String) -> String {
        return "\(homebrewPackages)_\(type)"
    }
    
    static func updateInfo(for bundleId: String) -> String {
        return "\(updateInfo)_\(bundleId)"
    }
}

// MARK: - Helper Functions
private func getAppVersion() -> String {
    return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
}

// MARK: - Metadata Caching Extensions
extension MetadataCache {
    func cacheAppMetadata(_ metadata: [String: Any], for path: String) {
        store(metadata, forKey: CacheKey.appMetadata(for: path))
    }
    
    func getCachedAppMetadata(for path: String) -> [String: Any]? {
        return retrieve([String: Any].self, forKey: CacheKey.appMetadata(for: path))
    }
    
    func cacheBundleInfo(_ bundleInfo: AppInfo, for path: String) {
        store(bundleInfo, forKey: CacheKey.bundleInfo(for: path))
    }
    
    func getCachedBundleInfo(for path: String) -> AppInfo? {
        return retrieve(AppInfo.self, forKey: CacheKey.bundleInfo(for: path))
    }
    
    func cacheFileSearchResults(_ results: [URL], for query: String) {
        store(results, forKey: CacheKey.fileSearchResults(for: query))
    }
    
    func getCachedFileSearchResults(for query: String) -> [URL]? {
        return retrieve([URL].self, forKey: CacheKey.fileSearchResults(for: query))
    }
    
    func cacheHomebrewPackages(_ packages: [HomebrewPackage], for type: String) {
        store(packages, forKey: CacheKey.homebrewPackages(for: type))
    }
    
    func getCachedHomebrewPackages(for type: String) -> [HomebrewPackage]? {
        return retrieve([HomebrewPackage].self, forKey: CacheKey.homebrewPackages(for: type))
    }
    
    func cacheUpdateInfo(_ updateInfo: UpdateInfo, for bundleId: String) {
        store(updateInfo, forKey: CacheKey.updateInfo(for: bundleId))
    }
    
    func getCachedUpdateInfo(for bundleId: String) -> UpdateInfo? {
        return retrieve(UpdateInfo.self, forKey: CacheKey.updateInfo(for: bundleId))
    }
}
