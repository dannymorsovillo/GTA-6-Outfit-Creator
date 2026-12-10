//
//  LandingViewModel.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
//
//  The catalog has two sections:
//    • Items: single clothing pieces from the bundled gta6-hash-database list
//    • Outfits: full outfits from the vice-city.app API
//  Both share search, favorites and the favorites filter.
//

import Foundation
import Observation

@MainActor
@Observable
final class LandingViewModel {
    enum State {
        case idle
        case loading
        case loaded([Outfit])
        case failed(String)
    }

    enum CatalogSection: String, CaseIterable, Identifiable {
        case items
        case outfits

        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    // MARK: Shared

    var section: CatalogSection = .items
    var searchText = ""
    var showFavoritesOnly = false
    private(set) var favoriteIDs: Set<String> = []
    var errorMessage: String?

    // MARK: Outfits (vice-city.app)

    private(set) var state: State = .idle

    // MARK: Items (gta6-hash-database)

    private(set) var items: [ClothingItem] = []
    private(set) var itemsLoaded = false
    /// nil = both characters.
    var characterFilter: Outfit.Character?
    /// nil = every slot.
    var slotFilter: OutfitPiece.Slot?

    /// Depend on protocols, not on vice-city.app, the bundled file or SwiftData, so sources can be swapped.
    @ObservationIgnored private let repository: OutfitRepository
    @ObservationIgnored private let itemRepository: ClothingItemRepository?
    @ObservationIgnored private let favorites: FavoritesRepository

    init(
        repository: OutfitRepository,
        favorites: FavoritesRepository,
        items: ClothingItemRepository? = nil
    ) {
        self.repository = repository
        self.favorites = favorites
        self.itemRepository = items
    }

    // MARK: - Visible lists

    /// The outfits to show, with search and the favorites filter applied.
    var visibleOutfits: [Outfit] {
        guard case .loaded(let outfits) = state else { return [] }
        let query = trimmedQuery
        return outfits.filter { outfit in
            (!showFavoritesOnly || favoriteIDs.contains(outfit.id))
                && (query.isEmpty
                    || outfit.name.localizedCaseInsensitiveContains(query)
                    || outfit.description.localizedCaseInsensitiveContains(query)
                    || (outfit.storeName?.localizedCaseInsensitiveContains(query) ?? false))
        }
    }

    /// The items to show, with search, character, slot and favorites filters applied.
    var visibleItems: [ClothingItem] {
        let query = trimmedQuery
        return items.filter { item in
            (!showFavoritesOnly || favoriteIDs.contains(item.id))
                && (characterFilter == nil || item.character == characterFilter)
                && (slotFilter == nil || item.slot == slotFilter)
                && (query.isEmpty || item.name.localizedCaseInsensitiveContains(query))
        }
    }

    /// True when a character or slot filter is narrowing the item list.
    var hasItemFilters: Bool {
        characterFilter != nil || slotFilter != nil
    }

    func clearItemFilters() {
        characterFilter = nil
        slotFilter = nil
    }

    private var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Loading

    /// Loads both sections. Each one's failure only affects its own section.
    func load() async {
        await loadItems()
        await loadOutfits()
    }

    func loadItems() async {
        guard !itemsLoaded else { return }
        if let itemRepository {
            do {
                items = try await itemRepository.fetchItems()
            } catch {
                errorMessage = "Couldn't load clothing items: \(error.localizedDescription)"
            }
        }
        itemsLoaded = true
    }

    func loadOutfits() async {
        loadFavorites()
        // Keep showing the current list while refreshing.
        if case .loaded = state {} else { state = .loading }
        do {
            state = .loaded(try await repository.fetchOutfits())
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Pull-to-refresh on Outfits: skips the cache. If it fails while a list is showing,
    /// the list stays and an alert explains why (e.g. the daily API limit).
    func refresh() async {
        loadFavorites()
        do {
            state = .loaded(try await repository.refreshOutfits())
        } catch {
            if case .loaded = state {
                errorMessage = "Couldn't refresh outfits: \(error.localizedDescription)"
            } else {
                state = .failed(error.localizedDescription)
            }
        }
    }

    // MARK: - Favorites (outfit and item ids never overlap: "outfit.…" vs a hex hash)

    func isFavorite(_ outfit: Outfit) -> Bool { isFavorite(id: outfit.id) }
    func toggleFavorite(_ outfit: Outfit) { toggleFavorite(id: outfit.id) }

    func isFavorite(_ item: ClothingItem) -> Bool { isFavorite(id: item.id) }
    func toggleFavorite(_ item: ClothingItem) { toggleFavorite(id: item.id) }

    private func isFavorite(id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    private func toggleFavorite(id: String) {
        let newValue = !isFavorite(id: id)
        do {
            try favorites.setFavorite(id, newValue)
            if newValue { favoriteIDs.insert(id) } else { favoriteIDs.remove(id) }
        } catch {
            errorMessage = "Couldn't save favorite: \(error.localizedDescription)"
        }
    }

    private func loadFavorites() {
        do {
            favoriteIDs = try favorites.favoriteIDs()
        } catch {
            errorMessage = "Couldn't load favorites: \(error.localizedDescription)"
        }
    }
}
