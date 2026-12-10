//
//  CustomOutfitsViewModel.swift
//  GTA 6 Outfit Creator
//

import Foundation
import Observation

@MainActor
@Observable
final class CustomOutfitsViewModel {
    private(set) var outfits: [CustomOutfit] = []
    var errorMessage: String?
    /// Clothing stores for the piece editor's store picker. Empty until loaded,
    /// or if they couldn't be loaded (the picker then lets the user type a store).
    private(set) var stores: [ClothingStore] = []
    /// Individual clothing items for the piece editor's item picker.
    private(set) var clothingItems: [ClothingItem] = []

    @ObservationIgnored private let repository: CustomOutfitRepository
    @ObservationIgnored private let storeRepository: ClothingStoreRepository?
    @ObservationIgnored private let itemRepository: ClothingItemRepository?

    init(
        repository: CustomOutfitRepository,
        stores: ClothingStoreRepository? = nil,
        items: ClothingItemRepository? = nil
    ) {
        self.repository = repository
        self.storeRepository = stores
        self.itemRepository = items
    }

    func load() {
        do {
            outfits = try repository.fetchAll()
        } catch {
            errorMessage = "Couldn't load your outfits: \(error.localizedDescription)"
        }
    }

    /// Saves a new or edited outfit. Returns false if it couldn't be saved.
    @discardableResult
    func save(_ outfit: CustomOutfit) -> Bool {
        var outfit = outfit
        outfit.name = outfit.name.trimmingCharacters(in: .whitespacesAndNewlines)
        // Drop pieces the user added but left blank.
        outfit.pieces.removeAll { $0.name.trimmingCharacters(in: .whitespaces).isEmpty }
        outfit.updatedAt = .now
        guard outfit.isValid else { return false }

        do {
            try repository.save(outfit)
            load()
            return true
        } catch {
            errorMessage = "Couldn't save \"\(outfit.name)\": \(error.localizedDescription)"
            return false
        }
    }

    /// Loads the store list once. Failures stay quiet: the store picker still
    /// works with typed names, so there's no need to interrupt the user.
    func loadStores() async {
        guard stores.isEmpty, let storeRepository else { return }
        stores = (try? await storeRepository.fetchStores()) ?? []
    }

    /// Loads the clothing item list once. Like stores, failures stay quiet:
    /// the item picker still lets the user type a name.
    func loadClothingItems() async {
        guard clothingItems.isEmpty, let itemRepository else { return }
        clothingItems = (try? await itemRepository.fetchItems()) ?? []
    }

    func delete(_ outfit: CustomOutfit) {
        do {
            try repository.delete(id: outfit.id)
            outfits.removeAll { $0.id == outfit.id }
        } catch {
            errorMessage = "Couldn't delete \"\(outfit.name)\": \(error.localizedDescription)"
        }
    }
}
