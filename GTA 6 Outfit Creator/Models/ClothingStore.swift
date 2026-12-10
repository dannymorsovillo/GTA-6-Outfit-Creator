//
//  ClothingStore.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// A clothing store in Leonida, e.g. "Alpha Sports". Used to pick where a
/// custom outfit's piece comes from. Codable only so the store list can be cached.
struct ClothingStore: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    /// What kind of store it is, e.g. "Sports store" or "Thrift store".
    let kind: String?
    /// Neighborhoods with a branch, e.g. ["Downtown", "Ocean Beach"].
    let branches: [String]
    let priceRange: ClosedRange<Int>?
}
