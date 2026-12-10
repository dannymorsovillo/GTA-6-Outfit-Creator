//
//  UserDataRepositories.swift
//  GTA 6 Outfit Creator
//
//  Interfaces for data the user creates. It stays on the device:
//  the SwiftData implementations live in Persistence/SwiftData,
//  in-memory versions for previews and tests live in Mock/.
//

import Foundation

protocol FavoritesRepository {
    /// IDs of favorited catalog outfits (e.g. "outfit.bargain-world-ensemble").
    func favoriteIDs() throws -> Set<String>
    func setFavorite(_ outfitID: String, _ isFavorite: Bool) throws
}

protocol CustomOutfitRepository {
    /// Newest-edited first.
    func fetchAll() throws -> [CustomOutfit]
    /// Inserts a new outfit, or updates the one with the same `id`.
    func save(_ outfit: CustomOutfit) throws
    func delete(id: UUID) throws
}
