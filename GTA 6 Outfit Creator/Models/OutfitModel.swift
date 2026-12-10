//
//  OutfitModel.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
//

import Foundation

/// The app's own outfit type. Views and view models only ever use this,
/// never the API's JSON shape (see `Networking/ViceCity` for that).
/// Codable only so the catalog cache can save it to disk.
struct Outfit: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let description: String
    let character: Character?
    let style: String?
    let storeName: String?
    let priceRange: ClosedRange<Int>?
    let imageURL: URL?
    let thumbnailURL: URL?
    /// Image credit the API's terms ask us to show next to the photo.
    let imageCredit: String?

    enum Character: String, CaseIterable, Codable {
        case jason
        case lucia

        var displayName: String { rawValue.capitalized }
    }
}
