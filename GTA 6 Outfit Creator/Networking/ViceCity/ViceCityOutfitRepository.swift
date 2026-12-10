//
//  ViceCityOutfitRepository.swift
//  GTA 6 Outfit Creator
//
//  The vice-city.app implementation of `OutfitRepository`.
//

import Foundation

struct ViceCityOutfitRepository: OutfitRepository {
    var client: ViceCityClient

    init(client: ViceCityClient) {
        self.client = client
    }

    init(apiKey: String, session: URLSession = .shared) {
        self.init(client: ViceCityClient(apiKey: apiKey, session: session))
    }

    /// Reads `ViceCityAPIKey` from Info.plist if set, otherwise falls back to the demo key.
    static func fromBundle(_ bundle: Bundle = .main) -> ViceCityOutfitRepository {
        ViceCityOutfitRepository(client: .fromBundle(bundle))
    }

    /// Fetches every page of the outfit catalog.
    func fetchOutfits() async throws -> [Outfit] {
        let dtos: [ViceCityOutfitDTO] = try await client.fetchAll(
            "outfits",
            query: [URLQueryItem(name: "include", value: "images")],
            id: \.id
        )
        return dtos.map(ViceCityOutfitAdapter.toDomain)
    }
}
