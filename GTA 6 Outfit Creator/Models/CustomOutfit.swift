//
//  CustomOutfit.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// An outfit the user builds themselves. A plain value type: views and view models
/// edit copies of it, and a repository decides how it's stored (SwiftData today).
struct CustomOutfit: Identifiable, Hashable {
    var id = UUID()
    var name: String = ""
    var character: Outfit.Character?
    var pieces: [OutfitPiece] = []
    var notes: String = ""
    var createdAt = Date()
    var updatedAt = Date()

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

/// One clothing item in a custom outfit, e.g. "Cuban shirt" from "Bargain World".
struct OutfitPiece: Identifiable, Hashable {
    var id = UUID()
    var slot: Slot = .top
    var name: String = ""
    var store: String = ""

    enum Slot: String, CaseIterable, Identifiable {
        case headwear, top, bottom, shoes, accessory

        var id: String { rawValue }

        var displayName: String { rawValue.capitalized }

        var systemImage: String {
            switch self {
            case .headwear: "hat.cap"
            case .top: "tshirt"
            case .bottom: "figure.walk"
            case .shoes: "shoe"
            case .accessory: "eyeglasses"
            }
        }
    }
}
