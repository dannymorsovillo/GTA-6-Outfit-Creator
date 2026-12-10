//
//  ViceCityDTOs.swift
//  GTA 6 Outfit Creator
//
//  Data transfer objects: an exact mirror of the vice-city.app API JSON
//  (https://vice-city.app/developers). Only this folder knows this shape.
//  If the API changes its format, these and the adapter are what you edit.
//

import Foundation

/// The `{ "data": [...], "links": {...}, "meta": {...} }` envelope every list endpoint returns.
struct ViceCityListResponse<Item: Decodable>: Decodable {
    let data: [Item]
    /// Paging links. `nextCursor` is nil on the last page.
    let links: Links?

    struct Links: Decodable {
        let nextCursor: String?

        enum CodingKeys: String, CodingKey {
            case nextCursor = "next_cursor"
        }
    }
}

/// One entry of `GET /api/v1/outfits?lang=en&include=images`.
/// Mostly optionals, so one unexpected `null` doesn't fail the whole list.
struct ViceCityOutfitDTO: Decodable {
    let id: String
    let name: String
    let summary: String?
    let attributes: Attributes
    let images: [Image]?

    struct Attributes: Decodable {
        let kind: String?
        let character: String?
        let style: String?
        let store: String?
        let price: Price?
    }

    struct Price: Decodable {
        let min: Int
        let max: Int
    }

    struct Image: Decodable {
        let url: URL
        let medium: URL?
        let thumbnail: URL?
        let kind: String?
        let credit: String?
    }
}

/// One entry of `GET /api/v1/clothing-stores?lang=en`.
struct ViceCityClothingStoreDTO: Decodable {
    let id: String
    let name: String
    let attributes: Attributes

    struct Attributes: Decodable {
        let kind: String?
        /// Comma-separated neighborhoods, e.g. "Downtown, Ocean Beach, Waning Sands".
        let branches: String?
        let price: ViceCityOutfitDTO.Price?
    }
}
