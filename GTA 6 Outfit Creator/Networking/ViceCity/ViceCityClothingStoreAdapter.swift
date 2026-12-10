//
//  ViceCityClothingStoreAdapter.swift
//  GTA 6 Outfit Creator
//
//  Translates the API's clothing-store DTO into the app's `ClothingStore` model.
//

import Foundation

enum ViceCityClothingStoreAdapter {
    static func toDomain(_ dto: ViceCityClothingStoreDTO) -> ClothingStore {
        ClothingStore(
            id: dto.id,
            name: dto.name,
            kind: dto.attributes.kind.flatMap { $0.isEmpty ? nil : $0 },
            branches: (dto.attributes.branches ?? "")
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty },
            priceRange: priceRange(dto.attributes.price)
        )
    }

    private static func priceRange(_ price: ViceCityOutfitDTO.Price?) -> ClosedRange<Int>? {
        // Guard against bad data: min...max traps at runtime if min > max.
        guard let price, price.min <= price.max else { return nil }
        return price.min...price.max
    }
}
