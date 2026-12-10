//
//  OutfitRepository.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// The interface view models depend on. Each data source (the vice-city.app API,
/// a mock, a cache, a future backend) is an adapter that conforms to it.
protocol OutfitRepository {
    /// Normal load. Implementations may answer from a cache.
    func fetchOutfits() async throws -> [Outfit]

    /// User-requested refresh (pull-to-refresh): skips any cache and gets fresh data.
    /// Throws if fresh data can't be fetched, so the user knows the refresh failed.
    func refreshOutfits() async throws -> [Outfit]
}

extension OutfitRepository {
    /// Sources without a cache (the API itself, mocks) have nothing to skip.
    func refreshOutfits() async throws -> [Outfit] {
        try await fetchOutfits()
    }
}
