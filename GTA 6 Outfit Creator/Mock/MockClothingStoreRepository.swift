//
//  MockClothingStoreRepository.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// Hard-coded stores for previews and tests, so they never spend API requests.
struct MockClothingStoreRepository: ClothingStoreRepository {
    var stores: [ClothingStore] = ClothingStore.samples
    var error: Error?

    func fetchStores() async throws -> [ClothingStore] {
        if let error { throw error }
        return stores
    }
}

extension ClothingStore {
    static let samples: [ClothingStore] = [
        ClothingStore(
            id: "clothing_store.alines-thrift-store",
            name: "Aline's Thrift Store",
            kind: "Thrift store",
            branches: ["La Perle"],
            priceRange: 13...159
        ),
        ClothingStore(
            id: "clothing_store.alpha-sports",
            name: "Alpha Sports",
            kind: "Sports store",
            branches: ["Downtown", "Ocean Beach", "Waning Sands"],
            priceRange: 22...360
        ),
        ClothingStore(
            id: "clothing_store.bargain-world",
            name: "Bargain World",
            kind: nil,
            branches: [],
            priceRange: nil
        ),
    ]
}

/// Hard-coded clothing items for previews and tests.
struct MockClothingItemRepository: ClothingItemRepository {
    var items: [ClothingItem] = ClothingItem.samples

    func fetchItems() async throws -> [ClothingItem] { items }
}

extension ClothingItem {
    static let samples: [ClothingItem] = [
        ClothingItem(id: "1", name: "Classic Sneakers (White Mono)", character: .jason, slot: .shoes, isUnconfirmed: false),
        ClothingItem(id: "2", name: "Hawaiian Shirt (Blue Tropical Huts)", character: .jason, slot: .top, isUnconfirmed: false),
        ClothingItem(id: "3", name: "Scoop Neck Tank (White)", character: .lucia, slot: .top, isUnconfirmed: true),
        ClothingItem(id: "4", name: "Bargain Cap (Faded Black)", character: .jason, slot: .headwear, isUnconfirmed: false),
        ClothingItem(id: "5", name: "Cuffed Denim Shorts (Light Faded Indigo)", character: .lucia, slot: .bottom, isUnconfirmed: false),
    ]
}
