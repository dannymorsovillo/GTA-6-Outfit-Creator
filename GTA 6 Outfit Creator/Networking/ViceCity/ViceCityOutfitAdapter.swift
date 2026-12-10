//
//  ViceCityOutfitAdapter.swift
//  GTA 6 Outfit Creator
//
//  Translates the API's outfit DTO into the app's `Outfit` model.
//  Every decision about how API data maps onto the app lives here.
//

import Foundation

enum ViceCityOutfitAdapter {
    static func toDomain(_ dto: ViceCityOutfitDTO) -> Outfit {
        // The API sends a generic placeholder image for outfits without a photo yet.
        let photo = dto.images?.first { $0.kind != "placeholder" }

        return Outfit(
            id: dto.id,
            name: dto.name,
            description: dto.summary ?? "",
            character: dto.attributes.character.flatMap { Outfit.Character(rawValue: $0.lowercased()) },
            style: dto.attributes.style,
            storeName: dto.attributes.store,
            priceRange: priceRange(dto.attributes.price),
            imageURL: photo?.medium ?? photo?.url,
            thumbnailURL: photo?.thumbnail,
            imageCredit: photo?.credit
        )
    }

    private static func priceRange(_ price: ViceCityOutfitDTO.Price?) -> ClosedRange<Int>? {
        // Guard against bad data: min...max traps at runtime if min > max.
        guard let price, price.min <= price.max else { return nil }
        return price.min...price.max
    }
}
