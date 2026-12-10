//
//  ClothingItem.swift
//  GTA 6 Outfit Creator
//

import Foundation

/// One in-game clothing item, e.g. "Classic Sneakers (White Mono)" for Jason.
/// From the bundled list built by `Scripts/build_clothing_catalog.py`
/// (community research from gta6-hash-database, not official data).
struct ClothingItem: Identifiable, Hashable {
    let id: String
    /// Name with its color in brackets, as the game shows it.
    let name: String
    let character: Outfit.Character
    let slot: OutfitPiece.Slot
    /// True when the name was matched by pattern rather than read from game data.
    let isUnconfirmed: Bool
}

extension ClothingItem {
    /// The name without its color: "Classic Sneakers (White Mono)" → "Classic Sneakers".
    var baseName: String {
        guard let range = colorRange else { return name }
        return name[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
    }

    /// The color in brackets at the end of the name: "White Mono". Nil if there is none.
    var color: String? {
        guard let range = colorRange else { return nil }
        return String(name[range].dropFirst().dropLast())
    }

    /// The last "(…)" at the end of the name.
    private var colorRange: Range<String.Index>? {
        guard name.hasSuffix(")"), let open = name.lastIndex(of: "(") else { return nil }
        return open..<name.endIndex
    }

    /// Items for one slot, optionally one character, whose name contains `query`.
    /// Sorted by name. An empty query matches everything.
    static func matching(
        _ items: [ClothingItem],
        slot: OutfitPiece.Slot,
        character: Outfit.Character?,
        query: String
    ) -> [ClothingItem] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return items
            .filter { item in
                item.slot == slot
                    && (character == nil || item.character == character)
                    && (query.isEmpty || item.name.localizedCaseInsensitiveContains(query))
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
