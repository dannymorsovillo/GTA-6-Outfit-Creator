//
//  UserDataTests.swift
//  GTA 6 Outfit CreatorTests
//

import Foundation
import SwiftData
import Testing
@testable import GTA_6_Outfit_Creator

@MainActor
struct SwiftDataRepositoryTests {
    let container: ModelContainer
    let customOutfits: SwiftDataCustomOutfitRepository
    let favorites: SwiftDataFavoritesRepository

    init() throws {
        // In-memory store: same SwiftData code paths, nothing written to disk.
        container = try ModelContainer(
            for: Schema(UserDataSchema.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        customOutfits = SwiftDataCustomOutfitRepository(context: container.mainContext)
        favorites = SwiftDataFavoritesRepository(context: container.mainContext)
    }

    @Test func customOutfitRoundTripKeepsPieceOrder() throws {
        let outfit = CustomOutfit.samples[0]
        try customOutfits.save(outfit)

        let loaded = try #require(try customOutfits.fetchAll().first)
        #expect(loaded == outfit)
        #expect(loaded.pieces.map(\.name) == ["Cuban shirt", "Denim shorts", "Slides"])
    }

    @Test func savingAgainUpdatesInsteadOfDuplicating() throws {
        var outfit = CustomOutfit.samples[0]
        try customOutfits.save(outfit)

        outfit.name = "Beach Day 2"
        outfit.character = nil
        outfit.pieces = [OutfitPiece(slot: .shoes, name: "Flip-flops")]
        try customOutfits.save(outfit)

        let all = try customOutfits.fetchAll()
        #expect(all.count == 1)
        #expect(all[0] == outfit)
        // Old pieces are removed, not left orphaned in the store.
        #expect(try container.mainContext.fetchCount(FetchDescriptor<OutfitPieceRecord>()) == 1)
    }

    @Test func deleteRemovesOutfitAndItsPieces() throws {
        let outfit = CustomOutfit.samples[0]
        try customOutfits.save(outfit)
        try customOutfits.delete(id: outfit.id)

        #expect(try customOutfits.fetchAll().isEmpty)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<OutfitPieceRecord>()) == 0)
    }

    @Test func favoritesToggleWithoutDuplicates() throws {
        try favorites.setFavorite("outfit.a", true)
        try favorites.setFavorite("outfit.a", true)
        try favorites.setFavorite("outfit.b", true)
        #expect(try favorites.favoriteIDs() == ["outfit.a", "outfit.b"])

        try favorites.setFavorite("outfit.a", false)
        #expect(try favorites.favoriteIDs() == ["outfit.b"])
    }
}

@MainActor
struct ViewModelTests {

    @Test func saveTrimsNameAndDropsBlankPieces() {
        let viewModel = CustomOutfitsViewModel(repository: InMemoryCustomOutfitRepository())
        let draft = CustomOutfit(
            name: "  Night Out  ",
            pieces: [OutfitPiece(slot: .top, name: "Silk shirt"), OutfitPiece(slot: .shoes, name: "  ")]
        )

        #expect(viewModel.save(draft))
        #expect(viewModel.outfits.count == 1)
        #expect(viewModel.outfits[0].name == "Night Out")
        #expect(viewModel.outfits[0].pieces.map(\.name) == ["Silk shirt"])
    }

    @Test func saveRejectsBlankName() {
        let viewModel = CustomOutfitsViewModel(repository: InMemoryCustomOutfitRepository())
        #expect(!viewModel.save(CustomOutfit(name: "   ")))
        #expect(viewModel.outfits.isEmpty)
    }

    @Test func failedRefreshKeepsListAndShowsError() async {
        /// Loads fine once, then fails every refresh (like hitting the daily API limit).
        final class FailingRefresh: OutfitRepository {
            func fetchOutfits() async throws -> [Outfit] { Outfit.samples }
            func refreshOutfits() async throws -> [Outfit] { throw ViceCityAPIError.rateLimited }
        }
        let viewModel = LandingViewModel(repository: FailingRefresh(), favorites: InMemoryFavoritesRepository())
        await viewModel.loadOutfits()

        await viewModel.refresh()

        #expect(viewModel.visibleOutfits.count == 2)
        #expect(viewModel.errorMessage?.contains("Daily API limit") == true)
    }

    @Test func favoritesFilter() async {
        let viewModel = LandingViewModel(
            repository: MockOutfitRepository(),
            favorites: InMemoryFavoritesRepository()
        )
        await viewModel.loadOutfits()
        #expect(viewModel.visibleOutfits.count == 2)

        viewModel.toggleFavorite(Outfit.samples[1])
        viewModel.showFavoritesOnly = true
        #expect(viewModel.visibleOutfits.map(\.id) == [Outfit.samples[1].id])
    }
}
