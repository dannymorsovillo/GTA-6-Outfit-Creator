//
//  MockOutfitRepository.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// Hard-coded outfits for previews and tests, so they never spend
/// the API's daily request quota.
struct MockOutfitRepository: OutfitRepository {
    var outfits: [Outfit] = Outfit.samples
    var error: Error?

    func fetchOutfits() async throws -> [Outfit] {
        if let error { throw error }
        return outfits
    }
}
