//
//  CatalogTests.swift
//  GTA 6 Outfit CreatorTests
//
//  The catalog's Items section (gta6-hash-database) and the adapter behind it.
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct CatalogTests {

    private func makeViewModel(favorites: Set<String> = []) async -> LandingViewModel {
        let viewModel = LandingViewModel(
            repository: MockOutfitRepository(),
            favorites: InMemoryFavoritesRepository(ids: favorites),
            items: MockClothingItemRepository()
        )
        await viewModel.load()
        return viewModel
    }

    // MARK: Adapter

    @Test func adapterMapsAValidEntry() throws {
        let dto = HashDatabaseItemDTO(id: "abc", name: "Classic Sneakers (White Mono)", character: "Jason", slot: "shoes", unconfirmed: true)
        let item = try #require(HashDatabaseItemAdapter.toDomain(dto))
        #expect(item.character == .jason)
        #expect(item.slot == .shoes)
        #expect(item.isUnconfirmed)
        #expect(item.baseName == "Classic Sneakers")
        #expect(item.color == "White Mono")
    }

    @Test func adapterSkipsUnknownSlotsCharactersAndBlankNames() {
        #expect(HashDatabaseItemAdapter.toDomain(.init(id: "1", name: "Cape", character: "jason", slot: "cape", unconfirmed: nil)) == nil)
        #expect(HashDatabaseItemAdapter.toDomain(.init(id: "2", name: "Hat", character: "trevor", slot: "headwear", unconfirmed: nil)) == nil)
        #expect(HashDatabaseItemAdapter.toDomain(.init(id: "3", name: "  ", character: "lucia", slot: "top", unconfirmed: nil)) == nil)
    }

    @Test func nameWithoutColorKeepsWholeName() {
        let item = ClothingItem(id: "x", name: "Bath Towel", character: .lucia, slot: .accessory, isUnconfirmed: false)
        #expect(item.baseName == "Bath Towel")
        #expect(item.color == nil)
    }

    // MARK: View model

    @Test func loadFillsBothSections() async {
        let viewModel = await makeViewModel()
        #expect(viewModel.itemsLoaded)
        #expect(viewModel.visibleItems.count == ClothingItem.samples.count)
        #expect(viewModel.visibleOutfits.count == Outfit.samples.count)
    }

    @Test func itemFiltersCombine() async {
        let viewModel = await makeViewModel()

        viewModel.characterFilter = .lucia
        #expect(viewModel.visibleItems.allSatisfy { $0.character == .lucia })
        #expect(viewModel.hasItemFilters)

        viewModel.slotFilter = .top
        #expect(viewModel.visibleItems.map(\.name) == ["Scoop Neck Tank (White)"])

        viewModel.clearItemFilters()
        #expect(!viewModel.hasItemFilters)
        #expect(viewModel.visibleItems.count == ClothingItem.samples.count)
    }

    @Test func searchAppliesToBothSections() async {
        let viewModel = await makeViewModel()
        viewModel.searchText = " sneakers "
        #expect(viewModel.visibleItems.map(\.name) == ["Classic Sneakers (White Mono)"])

        viewModel.searchText = "Tactical"
        #expect(viewModel.visibleOutfits.map(\.name) == ["Big Shots Tactical Gear"])
    }

    @Test func favoritesWorkForItemsAndOutfitsSeparately() async {
        let viewModel = await makeViewModel()
        let item = ClothingItem.samples[2]

        viewModel.toggleFavorite(item)
        viewModel.showFavoritesOnly = true

        #expect(viewModel.visibleItems.map(\.id) == [item.id])
        #expect(viewModel.visibleOutfits.isEmpty)
    }

    // MARK: Shared source

    @Test func memoryCacheAsksTheSourceOnce() async throws {
        final class CountingSource: ClothingItemRepository {
            var calls = 0
            func fetchItems() async throws -> [ClothingItem] {
                calls += 1
                return ClothingItem.samples
            }
        }
        let source = CountingSource()
        let shared = MemoryCachedClothingItemRepository(source: source)

        _ = try await shared.fetchItems()
        _ = try await shared.fetchItems()

        #expect(source.calls == 1)
    }
}
