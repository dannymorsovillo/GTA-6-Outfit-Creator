//
//  ClothingItemTests.swift
//  GTA 6 Outfit CreatorTests
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct ClothingItemTests {

    /// The real bundled file (unit tests run inside the app, so Bundle.main is the app).
    @Test func bundledListLoadsWithEverySlotAndCharacter() async throws {
        let items = try await BundledClothingItemRepository().fetchItems()

        #expect(items.count > 1000)
        #expect(Set(items.map(\.slot)) == Set(OutfitPiece.Slot.allCases))
        #expect(Set(items.map(\.character)) == Set(Outfit.Character.allCases))
        #expect(items.allSatisfy { !$0.name.isEmpty })
    }

    @Test func missingFileThrows() async {
        let repository = BundledClothingItemRepository(resourceName: "DoesNotExist")
        await #expect(throws: BundledClothingItemRepository.LoadError.self) {
            try await repository.fetchItems()
        }
    }

    @Test func matchingFiltersBySlotCharacterAndQuery() {
        let items = ClothingItem.samples

        let jasonTops = ClothingItem.matching(items, slot: .top, character: .jason, query: "")
        #expect(jasonTops.map(\.name) == ["Hawaiian Shirt (Blue Tropical Huts)"])

        let anyTops = ClothingItem.matching(items, slot: .top, character: nil, query: "")
        #expect(anyTops.count == 2)

        let search = ClothingItem.matching(items, slot: .top, character: nil, query: "  tank ")
        #expect(search.map(\.name) == ["Scoop Neck Tank (White)"])
    }

    @Test func viewModelLoadsItems() async {
        let viewModel = CustomOutfitsViewModel(
            repository: InMemoryCustomOutfitRepository(),
            items: MockClothingItemRepository()
        )
        await viewModel.loadClothingItems()
        #expect(viewModel.clothingItems == ClothingItem.samples)
    }
}
