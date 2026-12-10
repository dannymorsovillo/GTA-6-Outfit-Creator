//
//  LandingViewModel.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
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

    private(set) var state: State = .idle
    private(set) var favoriteIDs: Set<String> = []
    var showFavoritesOnly = false
    var errorMessage: String?

    /// Depend on protocols, not on vice-city.app or SwiftData, so sources can be swapped.
    @ObservationIgnored private let repository: OutfitRepository
    @ObservationIgnored private let favorites: FavoritesRepository

    init(repository: OutfitRepository, favorites: FavoritesRepository) {
        self.repository = repository
        self.favorites = favorites
    }

    /// The outfits to show, with the favorites filter applied.
    var visibleOutfits: [Outfit] {
        guard case .loaded(let outfits) = state else { return [] }
        return showFavoritesOnly ? outfits.filter { favoriteIDs.contains($0.id) } : outfits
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

    /// Pull-to-refresh: skips the cache. If it fails while a list is showing,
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

    func isFavorite(_ outfit: Outfit) -> Bool {
        favoriteIDs.contains(outfit.id)
    }

    func toggleFavorite(_ outfit: Outfit) {
        let newValue = !isFavorite(outfit)
        do {
            try favorites.setFavorite(outfit.id, newValue)
            if newValue { favoriteIDs.insert(outfit.id) } else { favoriteIDs.remove(outfit.id) }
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
