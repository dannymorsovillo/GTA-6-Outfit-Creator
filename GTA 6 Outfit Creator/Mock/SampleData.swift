//
//  SampleData.swift
//  GTA 6 Outfit Creator
//
//  Hard-coded sample data used by previews, mocks and tests.
//

import Foundation

extension Outfit {
    static let samples: [Outfit] = [
        Outfit(
            id: "outfit.bargain-world-ensemble",
            name: "Bargain World Ensemble",
            description: "Cuban shirt and denim shorts: the cheapest full outfit in the game.",
            character: nil,
            style: "thrift store",
            storeName: "Bargain World",
            priceRange: 46...46,
            imageURL: nil,
            thumbnailURL: nil,
            imageCredit: nil
        ),
        Outfit(
            id: "outfit.big-shots-tactical-gear",
            name: "Big Shots Tactical Gear",
            description: "The tactical outfit from the Big Shots gun store in Hamlet.",
            character: .jason,
            style: "tactical",
            storeName: "Big Shots",
            priceRange: 86...96,
            imageURL: nil,
            thumbnailURL: nil,
            imageCredit: nil
        ),
    ]
}

extension CustomOutfit {
    static let samples: [CustomOutfit] = [
        CustomOutfit(
            name: "Beach Day",
            character: .lucia,
            pieces: [
                OutfitPiece(slot: .top, name: "Cuban shirt", store: "Bargain World"),
                OutfitPiece(slot: .bottom, name: "Denim shorts", store: "Bargain World"),
                OutfitPiece(slot: .shoes, name: "Slides", store: "Eris"),
            ],
            notes: "For Vice Beach missions."
        ),
        CustomOutfit(
            name: "Heist Night",
            character: .jason,
            pieces: [OutfitPiece(slot: .top, name: "Tactical vest", store: "Big Shots")]
        ),
    ]
}
