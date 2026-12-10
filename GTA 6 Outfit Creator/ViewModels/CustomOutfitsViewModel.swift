//
//  CustomOutfitsViewModel.swift
//  GTA 6 Outfit Creator
//

import Foundation
import Observation

@MainActor
@Observable
final class CustomOutfitsViewModel {
    private(set) var outfits: [CustomOutfit] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: CustomOutfitRepository

    init(repository: CustomOutfitRepository) {
        self.repository = repository
    }

    func load() {
        do {
            outfits = try repository.fetchAll()
        } catch {
            errorMessage = "Couldn't load your outfits: \(error.localizedDescription)"
        }
    }

    /// Saves a new or edited outfit. Returns false if it couldn't be saved.
    @discardableResult
    func save(_ outfit: CustomOutfit) -> Bool {
        var outfit = outfit
        outfit.name = outfit.name.trimmingCharacters(in: .whitespacesAndNewlines)
        // Drop pieces the user added but left blank.
        outfit.pieces.removeAll { $0.name.trimmingCharacters(in: .whitespaces).isEmpty }
        outfit.updatedAt = .now
        guard outfit.isValid else { return false }

        do {
            try repository.save(outfit)
            load()
            return true
        } catch {
            errorMessage = "Couldn't save \"\(outfit.name)\": \(error.localizedDescription)"
            return false
        }
    }

    func delete(_ outfit: CustomOutfit) {
        do {
            try repository.delete(id: outfit.id)
            outfits.removeAll { $0.id == outfit.id }
        } catch {
            errorMessage = "Couldn't delete \"\(outfit.name)\": \(error.localizedDescription)"
        }
    }
}
