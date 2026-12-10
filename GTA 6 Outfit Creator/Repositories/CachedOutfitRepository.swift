//
//  CachedOutfitRepository.swift
//  GTA 6 Outfit Creator
//
//  Wraps another OutfitRepository (the vice-city.app API) with an on-disk cache:
//    1. cache younger than `maxAge` → returned without any network call
//    2. otherwise → fetch, save, return
//    3. fetch fails (offline, daily limit hit) → return the old cache if there is one
//  `refreshOutfits()` (pull-to-refresh) skips step 1 and always fetches.
//
//  This keeps each device to about one API request a day and makes the catalog work offline.
//

import Foundation

struct CachedOutfitRepository: OutfitRepository {
    let remote: OutfitRepository
    let cache: OutfitCatalogCache
    var maxAge: TimeInterval = 24 * 60 * 60
    var now: () -> Date = Date.init

    func fetchOutfits() async throws -> [Outfit] {
        let cached = cache.load()

        if let cached, now().timeIntervalSince(cached.fetchedAt) < maxAge {
            return cached.outfits
        }

        do {
            return try await refreshOutfits()
        } catch {
            if let cached { return cached.outfits }
            throw error
        }
    }

    /// Always asks the remote, even if the cache is fresh, and saves the result.
    /// No fallback to the cache here: a failed pull-to-refresh should say so.
    func refreshOutfits() async throws -> [Outfit] {
        let fresh = try await remote.fetchOutfits()
        cache.save(CachedCatalog(fetchedAt: now(), outfits: fresh))
        return fresh
    }
}

struct CachedCatalog: Codable {
    let fetchedAt: Date
    let outfits: [Outfit]
}

/// A JSON file in the app's Caches folder. iOS may clear it when storage is low;
/// the repository then just fetches again.
struct OutfitCatalogCache {
    let fileURL: URL

    static let standard = OutfitCatalogCache(
        fileURL: URL.cachesDirectory.appending(path: "outfit-catalog.json")
    )

    func load() -> CachedCatalog? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        // An unreadable cache (e.g. after the Outfit model changed) is treated as no cache.
        return try? JSONDecoder().decode(CachedCatalog.self, from: data)
    }

    func save(_ catalog: CachedCatalog) {
        guard let data = try? JSONEncoder().encode(catalog) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
