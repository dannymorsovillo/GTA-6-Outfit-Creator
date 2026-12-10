//
//  ViceCityClothingStoreRepository.swift
//  GTA 6 Outfit Creator
//
//  The vice-city.app implementation of `ClothingStoreRepository`.
//

import Foundation

struct ViceCityClothingStoreRepository: ClothingStoreRepository {
    var client: ViceCityClient

    static func fromBundle(_ bundle: Bundle = .main) -> ViceCityClothingStoreRepository {
        ViceCityClothingStoreRepository(client: .fromBundle(bundle))
    }

    /// Fetches every clothing store, sorted by name (the API's default order).
    func fetchStores() async throws -> [ClothingStore] {
        let dtos: [ViceCityClothingStoreDTO] = try await client.fetchAll("clothing-stores", id: \.id)
        return dtos.map(ViceCityClothingStoreAdapter.toDomain)
    }
}
