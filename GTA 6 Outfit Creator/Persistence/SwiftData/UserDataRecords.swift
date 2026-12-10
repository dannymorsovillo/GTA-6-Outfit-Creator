//
//  UserDataRecords.swift
//  GTA 6 Outfit Creator
//
//  SwiftData storage types. Like the API DTOs, these mirror a storage format
//  and are only used inside Persistence/SwiftData. The rest of the app uses
//  the plain `CustomOutfit` / `OutfitPiece` structs.
//
//  If you change these, add new properties with default values so existing
//  users' data keeps loading (SwiftData migrates that automatically).
//

import Foundation
import SwiftData

/// Schema used by the app's ModelContainer. Add new @Model types here.
enum UserDataSchema {
    static let models: [any PersistentModel.Type] = [
        FavoriteRecord.self,
        CustomOutfitRecord.self,
        OutfitPieceRecord.self,
    ]
}

@Model
final class FavoriteRecord {
    @Attribute(.unique) var outfitID: String
    var addedAt: Date

    init(outfitID: String, addedAt: Date = .now) {
        self.outfitID = outfitID
        self.addedAt = addedAt
    }
}

@Model
final class CustomOutfitRecord {
    @Attribute(.unique) var id: UUID
    var name: String
    /// Raw value of `Outfit.Character`; nil means "any character".
    var characterRaw: String?
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \OutfitPieceRecord.outfit)
    var pieces: [OutfitPieceRecord] = []

    init(id: UUID, name: String, characterRaw: String?, notes: String, createdAt: Date, updatedAt: Date) {
        self.id = id
        self.name = name
        self.characterRaw = characterRaw
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model
final class OutfitPieceRecord {
    var id: UUID
    var slotRaw: String
    var name: String
    var store: String
    /// SwiftData relationships are unordered, so keep the user's order explicitly.
    var position: Int
    var outfit: CustomOutfitRecord?

    init(id: UUID, slotRaw: String, name: String, store: String, position: Int) {
        self.id = id
        self.slotRaw = slotRaw
        self.name = name
        self.store = store
        self.position = position
    }
}
