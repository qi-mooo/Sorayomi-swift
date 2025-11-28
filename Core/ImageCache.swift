import Foundation
import UIKit
import CryptoKit

class ImageCache {
    static let shared = ImageCache()
    
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    
    private var preloadingURLs: Set<URL> = []
    private let preloadLock = NSLock()
    
    // Default limit 500MB
    var maxCacheSize: Int64 = 500 * 1024 * 1024 {
        didSet {
            UserDefaults.standard.set(maxCacheSize, forKey: "maxCacheSize")
            cleanOldCacheIfNeeded()
        }
    }
    
    init() {
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        cacheDirectory = paths[0].appendingPathComponent("ImageCache")
        
        if let savedSize = UserDefaults.standard.object(forKey: "maxCacheSize") as? Int64 {
            maxCacheSize = savedSize
        }
        
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    private func cacheFileURL(for url: URL) -> URL {
        let fileName = SHA256.hash(data: url.absoluteString.data(using: .utf8)!).compactMap { String(format: "%02x", $0) }.joined()
        return cacheDirectory.appendingPathComponent(fileName)
    }
    
    func getImage(for url: URL) async throws -> UIImage {
        let fileURL = cacheFileURL(for: url)
        
        // Check disk cache
        if fileManager.fileExists(atPath: fileURL.path),
           let data = try? Data(contentsOf: fileURL),
           let image = UIImage(data: data) {
            return image
        }
        
        // Download
        let (data, _) = try await URLSession.shared.data(from: url)
        
        // Save to disk
        try? data.write(to: fileURL)
        
        // Clean cache if needed
        cleanOldCacheIfNeeded()
        
        guard let image = UIImage(data: data) else {
            throw URLError(.cannotDecodeContentData)
        }
        
        return image
    }
    
    private func cleanOldCacheIfNeeded() {
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }
            
            guard let urls = try? self.fileManager.contentsOfDirectory(at: self.cacheDirectory, includingPropertiesForKeys: [.fileSizeKey, .contentAccessDateKey]) else { return }
            
            let currentSize: Int64 = urls.reduce(0) { total, url in
                let values = try? url.resourceValues(forKeys: [.fileSizeKey])
                return total + Int64(values?.fileSize ?? 0)
            }
            
            if currentSize > self.maxCacheSize {
                // Sort by last access date
                let sortedFiles = urls.sorted { url1, url2 in
                    let date1 = (try? url1.resourceValues(forKeys: [.contentAccessDateKey]).contentAccessDate) ?? Date.distantPast
                    let date2 = (try? url2.resourceValues(forKeys: [.contentAccessDateKey]).contentAccessDate) ?? Date.distantPast
                    return date1 < date2
                }
                
                var sizeToDelete = currentSize - self.maxCacheSize
                for url in sortedFiles {
                    if let fileSize = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) {
                        try? self.fileManager.removeItem(at: url)
                        sizeToDelete -= Int64(fileSize)
                        if sizeToDelete <= 0 { break }
                    }
                }
            }
        }
    }
    
    func preload(urls: [URL]) {
        Task {
            var urlsToLoad: [URL] = []
            
            preloadLock.lock()
            for url in urls {
                if !preloadingURLs.contains(url) {
                    // Optimization: Check existence synchronously (or cached check)
                    // Note: cacheFileURL is fast.
                    if !fileManager.fileExists(atPath: cacheFileURL(for: url).path) {
                        preloadingURLs.insert(url)
                        urlsToLoad.append(url)
                    }
                }
            }
            preloadLock.unlock()
            
            for url in urlsToLoad {
                _ = try? await getImage(for: url)
                
                preloadLock.lock()
                preloadingURLs.remove(url)
                preloadLock.unlock()
            }
        }
    }
    
    func clearCache() {
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    func cacheSize() -> String {
        guard let urls = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey]),
              !urls.isEmpty else { return "0 MB" }
        
        let size = urls.reduce(0) { total, url in
            let values = try? url.resourceValues(forKeys: [.fileSizeKey])
            return total + (values?.fileSize ?? 0)
        }
        
        let mb = Double(size) / 1024 / 1024
        return String(format: "%.1f MB", mb)
    }
}
