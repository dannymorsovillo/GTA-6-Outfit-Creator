//
//  OutfitRepository.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// The interface view models depend on. Each data source (the vice-city.app API,
/// a mock, a cache, a future backend) is an adapter that conforms to it.
protocol OutfitRepository {
    func fetchOutfits() async throws -> [Outfit]
}
