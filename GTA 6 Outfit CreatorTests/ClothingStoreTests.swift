//
//  ClothingStoreTests.swift
//  GTA 6 Outfit CreatorTests
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct ClothingStoreTests {

    /// Trimmed copy of a real `GET /api/v1/clothing-stores?lang=en` response.
    static let json = """
    {
      "data": [
        {
          "id": "clothing_store.alpha-sports",
          "type": "clothing_store",
          "name": "Alpha Sports",
          "summary": "Six sports stores.",
          "attributes": {
            "kind": "Sports store",
            "branches": "Downtown, Ocean Beach, Waning Sands",
            "price": { "min": 22, "max": 360 },
            "characters": "Jason and Lucia"
          }
        },
        {
          "id": "clothing_store.mystery",
          "name": "Mystery Store",
          "attributes": { "kind": "", "branches": null, "price": { "min": 50, "max": 10 } }
        }
      ],
      "links": { "next_cursor": null }
    }
    """

    private func decodeStores() throws -> [ClothingStore] {
        let response = try JSONDecoder().decode(
            ViceCityListResponse<ViceCityClothingStoreDTO>.self,
            from: Data(Self.json.utf8)
        )
        return response.data.map(ViceCityClothingStoreAdapter.toDomain)
    }

    @Test func adapterMapsFieldsAndSplitsBranches() throws {
        let store = try #require(try decodeStores().first)
        #expect(store.id == "clothing_store.alpha-sports")
        #expect(store.name == "Alpha Sports")
        #expect(store.kind == "Sports store")
        #expect(store.branches == ["Downtown", "Ocean Beach", "Waning Sands"])
        #expect(store.priceRange == 22...360)
    }

    @Test func adapterHandlesMissingAndBadValues() throws {
        let store = try decodeStores()[1]
        #expect(store.kind == nil)          // empty string treated as missing
        #expect(store.branches.isEmpty)     // null branches
        #expect(store.priceRange == nil)    // min > max would crash as a range
    }

    @Test func cacheServesFreshListWithoutFetching() async throws {
        let fileURL = URL.temporaryDirectory.appending(path: "stores-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let first = CachedClothingStoreRepository(remote: MockClothingStoreRepository(), fileURL: fileURL)
        _ = try await first.fetchStores()

        // Same file, but the remote now fails: a fresh cache means it isn't even asked.
        let second = CachedClothingStoreRepository(
            remote: MockClothingStoreRepository(error: ViceCityAPIError.rateLimited),
            fileURL: fileURL
        )
        let stores = try await second.fetchStores()
        #expect(stores == ClothingStore.samples)
    }

    @Test func viewModelLoadsStoresAndStaysQuietOnFailure() async {
        let working = CustomOutfitsViewModel(
            repository: InMemoryCustomOutfitRepository(),
            stores: MockClothingStoreRepository()
        )
        await working.loadStores()
        #expect(working.stores == ClothingStore.samples)

        let failing = CustomOutfitsViewModel(
            repository: InMemoryCustomOutfitRepository(),
            stores: MockClothingStoreRepository(error: ViceCityAPIError.rateLimited)
        )
        await failing.loadStores()
        #expect(failing.stores.isEmpty)
        #expect(failing.errorMessage == nil)
    }
}
