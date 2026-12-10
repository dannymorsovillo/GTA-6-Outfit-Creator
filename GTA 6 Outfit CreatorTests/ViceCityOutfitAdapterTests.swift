//
//  ViceCityOutfitAdapterTests.swift
//  GTA 6 Outfit CreatorTests
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct ViceCityOutfitAdapterTests {

    /// Trimmed copy of a real `GET /api/v1/outfits?lang=en&include=images` response.
    static let json = """
    {
      "data": [
        {
          "id": "outfit.bargain-world-ensemble",
          "name": "Bargain World Ensemble",
          "summary": "Cuban shirt and denim shorts.",
          "attributes": { "kind": "store_outfit", "character": null, "style": "thrift store",
                          "store": "Bargain World", "price": { "min": 46, "max": 46 } },
          "images": [
            { "url": "https://example.com/a.webp", "medium": "https://example.com/m/a.webp",
              "thumbnail": "https://example.com/t/a.webp", "kind": "screenshot", "credit": "© PowerPyx" }
          ]
        },
        {
          "id": "outfit.big-shots-tactical-gear",
          "name": "Big Shots Tactical Gear",
          "summary": null,
          "attributes": { "character": "Jason", "store": "Big Shots", "price": { "min": 96, "max": 86 } },
          "images": [ { "url": "https://example.com/placeholder.webp", "kind": "placeholder" } ]
        }
      ],
      "links": { "next_cursor": null },
      "meta": { "total": 2 }
    }
    """

    func decode() throws -> [Outfit] {
        let envelope = try JSONDecoder().decode(
            ViceCityListResponse<ViceCityOutfitDTO>.self,
            from: Data(Self.json.utf8)
        )
        return envelope.data.map { ViceCityOutfitAdapter.toDomain($0) }
    }

    @Test func mapsFieldsIntoDomainModel() throws {
        let outfit = try decode()[0]
        #expect(outfit.id == "outfit.bargain-world-ensemble")
        #expect(outfit.name == "Bargain World Ensemble")
        #expect(outfit.description == "Cuban shirt and denim shorts.")
        #expect(outfit.character == nil)
        #expect(outfit.storeName == "Bargain World")
        #expect(outfit.priceRange == 46...46)
        #expect(outfit.imageURL?.absoluteString == "https://example.com/m/a.webp")
        #expect(outfit.thumbnailURL?.absoluteString == "https://example.com/t/a.webp")
        #expect(outfit.imageCredit == "© PowerPyx")
    }

    @Test func handlesMissingAndBadData() throws {
        let outfit = try decode()[1]
        #expect(outfit.character == .jason)       // "Jason" → .jason
        #expect(outfit.description == "")          // null summary
        #expect(outfit.priceRange == nil)          // min > max would crash a ClosedRange
        #expect(outfit.imageURL == nil)            // placeholder image skipped
    }
}
