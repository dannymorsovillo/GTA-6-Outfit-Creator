//
//  CachedOutfitRepositoryTests.swift
//  GTA 6 Outfit CreatorTests
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct CachedOutfitRepositoryTests {

    /// Counts calls, so tests can check whether the network would have been hit.
    final class CountingRemote: OutfitRepository {
        var calls = 0
        var result: Result<[Outfit], Error>

        init(_ result: Result<[Outfit], Error>) { self.result = result }

        func fetchOutfits() async throws -> [Outfit] {
            calls += 1
            return try result.get()
        }
    }

    let cache = OutfitCatalogCache(
        fileURL: FileManager.default.temporaryDirectory.appending(path: "catalog-\(UUID().uuidString).json")
    )
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let oneOutfit = [Outfit.samples[0]]
    let twoOutfits = Outfit.samples

    @Test func firstLoadFetchesAndSaves() async throws {
        let remote = CountingRemote(.success(twoOutfits))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start })

        #expect(try await repo.fetchOutfits() == twoOutfits)
        #expect(remote.calls == 1)
        #expect(cache.load()?.outfits == twoOutfits)
    }

    @Test func freshCacheSkipsTheNetwork() async throws {
        cache.save(CachedCatalog(fetchedAt: start, outfits: oneOutfit))
        let remote = CountingRemote(.success(twoOutfits))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start.addingTimeInterval(3600) })

        #expect(try await repo.fetchOutfits() == oneOutfit)
        #expect(remote.calls == 0)
    }

    @Test func staleCacheRefetches() async throws {
        cache.save(CachedCatalog(fetchedAt: start, outfits: oneOutfit))
        let remote = CountingRemote(.success(twoOutfits))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start.addingTimeInterval(25 * 3600) })

        #expect(try await repo.fetchOutfits() == twoOutfits)
        #expect(remote.calls == 1)
    }

    @Test func failedFetchFallsBackToStaleCache() async throws {
        cache.save(CachedCatalog(fetchedAt: start, outfits: oneOutfit))
        let remote = CountingRemote(.failure(ViceCityAPIError.rateLimited))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start.addingTimeInterval(25 * 3600) })

        #expect(try await repo.fetchOutfits() == oneOutfit)
    }

    @Test func refreshSkipsFreshCacheAndSaves() async throws {
        cache.save(CachedCatalog(fetchedAt: start, outfits: oneOutfit))
        let later = start.addingTimeInterval(60)
        let remote = CountingRemote(.success(twoOutfits))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { later })

        #expect(try await repo.refreshOutfits() == twoOutfits)
        #expect(remote.calls == 1)
        #expect(cache.load()?.outfits == twoOutfits)
        #expect(cache.load()?.fetchedAt == later)
    }

    @Test func failedRefreshThrowsInsteadOfReturningCache() async {
        cache.save(CachedCatalog(fetchedAt: start, outfits: oneOutfit))
        let remote = CountingRemote(.failure(ViceCityAPIError.rateLimited))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start })

        await #expect(throws: ViceCityAPIError.self) {
            try await repo.refreshOutfits()
        }
        #expect(cache.load()?.outfits == oneOutfit)   // old cache left intact
    }

    @Test func failedFetchWithoutCacheThrows() async {
        let remote = CountingRemote(.failure(ViceCityAPIError.rateLimited))
        let repo = CachedOutfitRepository(remote: remote, cache: cache, now: { self.start })

        await #expect(throws: ViceCityAPIError.self) {
            try await repo.fetchOutfits()
        }
    }
}
