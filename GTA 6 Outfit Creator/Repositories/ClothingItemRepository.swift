//
//  ClothingItemRepository.swift
//  GTA 6 Outfit Creator
//
//  Where the list of individual clothing items comes from. Today that's a JSON file
//  bundled with the app (no network, no API quota), read through the hash-database
//  DTO and adapter in `Networking/HashDatabase`. Regenerate it with
//  `python3 Scripts/build_clothing_catalog.py`.
//

import Foundation

protocol ClothingItemRepository {
    func fetchItems() async throws -> [ClothingItem]
}

struct BundledClothingItemRepository: ClothingItemRepository {
    var bundle: Bundle = .main
    var resourceName = "ClothingItems"

    enum LoadError: Error {
        case missingFile
    }

    func fetchItems() async throws -> [ClothingItem] {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            throw LoadError.missingFile
        }
        let dtos = try JSONDecoder().decode([HashDatabaseItemDTO].self, from: Data(contentsOf: url))
        return dtos.compactMap(HashDatabaseItemAdapter.toDomain)
    }
}

/// Remembers the first result of another item repository, so the catalog and the
/// outfit editor can share one source without reading and decoding the file twice.
final class MemoryCachedClothingItemRepository: ClothingItemRepository {
    private let source: ClothingItemRepository
    private var cached: [ClothingItem]?

    init(source: ClothingItemRepository) {
        self.source = source
    }

    func fetchItems() async throws -> [ClothingItem] {
        if let cached { return cached }
        let items = try await source.fetchItems()
        cached = items
        return items
    }
}
