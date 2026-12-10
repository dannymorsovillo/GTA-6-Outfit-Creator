//
//  ClothingStoreRepository.swift
//  GTA 6 Outfit Creator
//
//  Where the list of clothing stores comes from, plus an on-disk cache for it.
//

import Foundation

protocol ClothingStoreRepository {
    func fetchStores() async throws -> [ClothingStore]
}

/// Wraps another store repository with an on-disk cache, like `CachedOutfitRepository`:
/// a fresh cache is returned without a request, and an old cache is used if the fetch fails.
/// Stores rarely change, so the cache is kept for a week by default.
struct CachedClothingStoreRepository: ClothingStoreRepository {
    let remote: ClothingStoreRepository
    let fileURL: URL
    var maxAge: TimeInterval = 7 * 24 * 60 * 60
    var now: () -> Date = Date.init

    static func standard(remote: ClothingStoreRepository) -> CachedClothingStoreRepository {
        CachedClothingStoreRepository(
            remote: remote,
            fileURL: URL.cachesDirectory.appending(path: "clothing-stores.json")
        )
    }

    func fetchStores() async throws -> [ClothingStore] {
        let cached = load()

        if let cached, now().timeIntervalSince(cached.fetchedAt) < maxAge {
            return cached.stores
        }

        do {
            let fresh = try await remote.fetchStores()
            save(CachedStores(fetchedAt: now(), stores: fresh))
            return fresh
        } catch {
            if let cached { return cached.stores }
            throw error
        }
    }

    private struct CachedStores: Codable {
        let fetchedAt: Date
        let stores: [ClothingStore]
    }

    private func load() -> CachedStores? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        // An unreadable cache (e.g. after the model changed) is treated as no cache.
        return try? JSONDecoder().decode(CachedStores.self, from: data)
    }

    private func save(_ stores: CachedStores) {
        guard let data = try? JSONEncoder().encode(stores) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
