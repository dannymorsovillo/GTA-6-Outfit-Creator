//
//  SwiftDataRepositories.swift
//  GTA 6 Outfit Creator
//
//  On-device implementations of the user data repositories.
//

import Foundation
import SwiftData

struct SwiftDataFavoritesRepository: FavoritesRepository {
    let context: ModelContext

    func favoriteIDs() throws -> Set<String> {
        Set(try context.fetch(FetchDescriptor<FavoriteRecord>()).map(\.outfitID))
    }

    func setFavorite(_ outfitID: String, _ isFavorite: Bool) throws {
        let existing = try context.fetch(FetchDescriptor<FavoriteRecord>(
            predicate: #Predicate { $0.outfitID == outfitID }
        ))
        if isFavorite, existing.isEmpty {
            context.insert(FavoriteRecord(outfitID: outfitID))
        } else if !isFavorite {
            existing.forEach(context.delete)
        }
        try context.save()
    }
}

struct SwiftDataCustomOutfitRepository: CustomOutfitRepository {
    let context: ModelContext

    func fetchAll() throws -> [CustomOutfit] {
        let descriptor = FetchDescriptor<CustomOutfitRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map { CustomOutfitRecordAdapter.toDomain($0) }
    }

    func save(_ outfit: CustomOutfit) throws {
        if let record = try record(id: outfit.id) {
            CustomOutfitRecordAdapter.apply(outfit, to: record, in: context)
        } else {
            let record = CustomOutfitRecordAdapter.makeRecord(outfit)
            context.insert(record)
            CustomOutfitRecordAdapter.apply(outfit, to: record, in: context)
        }
        try context.save()
    }

    func delete(id: UUID) throws {
        if let record = try record(id: id) {
            context.delete(record)   // pieces are removed too (cascade rule)
            try context.save()
        }
    }

    private func record(id: UUID) throws -> CustomOutfitRecord? {
        var descriptor = FetchDescriptor<CustomOutfitRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}

/// Converts between the SwiftData records and the app's `CustomOutfit` struct.
enum CustomOutfitRecordAdapter {
    static func toDomain(_ record: CustomOutfitRecord) -> CustomOutfit {
        CustomOutfit(
            id: record.id,
            name: record.name,
            character: record.characterRaw.flatMap(Outfit.Character.init(rawValue:)),
            pieces: record.pieces
                .sorted { $0.position < $1.position }
                .map { piece in
                    OutfitPiece(
                        id: piece.id,
                        slot: OutfitPiece.Slot(rawValue: piece.slotRaw) ?? .accessory,
                        name: piece.name,
                        store: piece.store
                    )
                },
            notes: record.notes,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
    }

    static func makeRecord(_ outfit: CustomOutfit) -> CustomOutfitRecord {
        CustomOutfitRecord(
            id: outfit.id,
            name: outfit.name,
            characterRaw: outfit.character?.rawValue,
            notes: outfit.notes,
            createdAt: outfit.createdAt,
            updatedAt: outfit.updatedAt
        )
    }

    /// Copies every field onto an existing record, replacing its pieces.
    static func apply(_ outfit: CustomOutfit, to record: CustomOutfitRecord, in context: ModelContext) {
        record.name = outfit.name
        record.characterRaw = outfit.character?.rawValue
        record.notes = outfit.notes
        record.updatedAt = outfit.updatedAt

        record.pieces.forEach(context.delete)
        record.pieces = outfit.pieces.enumerated().map { index, piece in
            OutfitPieceRecord(
                id: piece.id,
                slotRaw: piece.slot.rawValue,
                name: piece.name,
                store: piece.store,
                position: index
            )
        }
    }
}
