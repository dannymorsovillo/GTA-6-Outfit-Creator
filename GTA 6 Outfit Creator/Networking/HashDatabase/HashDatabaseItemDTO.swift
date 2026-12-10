//
//  HashDatabaseItemDTO.swift
//  GTA 6 Outfit Creator
//
//  Data transfer object: an exact mirror of one entry in the bundled
//  `ClothingItems.json`, which `Scripts/build_clothing_catalog.py` builds from
//  gta6-hash-database (https://github.com/NotHGM/gta6-hash-database).
//  Only this folder knows this shape; if the source or the script changes,
//  these and the adapter are what you edit.
//

import Foundation

struct HashDatabaseItemDTO: Decodable {
    /// The item's joaat hash from the game's save data, e.g. "1d80aa1e".
    let id: String
    /// Name with its color in brackets, e.g. "Eris Origins Shorts (Light Gray Heather Melange)".
    let name: String
    /// "jason" or "lucia".
    let character: String
    /// "headwear", "top", "bottom", "shoes" or "accessory".
    let slot: String
    /// True for names the database matched by pattern rather than read from game data.
    let unconfirmed: Bool?
}
