//
//  HashDatabaseItemAdapter.swift
//  GTA 6 Outfit Creator
//
//  Translates the bundled hash-database DTO into the app's `ClothingItem` model.
//

import Foundation

enum HashDatabaseItemAdapter {
    /// Returns nil for entries with a slot or character this app version doesn't know,
    /// so a newer data file can't break an older app.
    static func toDomain(_ dto: HashDatabaseItemDTO) -> ClothingItem? {
        guard let slot = OutfitPiece.Slot(rawValue: dto.slot),
              let character = Outfit.Character(rawValue: dto.character.lowercased()),
              !dto.name.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }

        return ClothingItem(
            id: dto.id,
            name: dto.name,
            character: character,
            slot: slot,
            isUnconfirmed: dto.unconfirmed ?? false
        )
    }
}
