//
//  InMemoryUserDataRepositories.swift
//  GTA 6 Outfit Creator
//
//  In-memory user data repositories for previews and tests.
//  Nothing is written to disk, so they never touch real saved data.
//

import Foundation

final class InMemoryFavoritesRepository: FavoritesRepository {
    private var ids: Set<String>

    init(ids: Set<String> = []) { self.ids = ids }

    func favoriteIDs() throws -> Set<String> { ids }

    func setFavorite(_ outfitID: String, _ isFavorite: Bool) throws {
        if isFavorite { ids.insert(outfitID) } else { ids.remove(outfitID) }
    }
}

final class InMemoryCustomOutfitRepository: CustomOutfitRepository {
    private var outfits: [UUID: CustomOutfit]

    init(outfits: [CustomOutfit] = []) {
        self.outfits = Dictionary(uniqueKeysWithValues: outfits.map { ($0.id, $0) })
    }

    func fetchAll() throws -> [CustomOutfit] {
        outfits.values.sorted { $0.updatedAt > $1.updatedAt }
    }

    func save(_ outfit: CustomOutfit) throws { outfits[outfit.id] = outfit }

    func delete(id: UUID) throws { outfits[id] = nil }
}
