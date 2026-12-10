//
//  ItemPickerView.swift
//  GTA 6 Outfit Creator
//
//  Searchable list of in-game clothing items for one piece of a custom outfit,
//  filtered to the piece's slot (and the outfit's character, if it has one).
//  Writes the item's name, so pieces stay plain text; a typed name can be used too.
//

import SwiftUI

struct ItemPickerView: View {
    @Binding var selection: String
    let items: [ClothingItem]
    let slot: OutfitPiece.Slot
    /// The outfit's character; nil ("Any") shows both characters' items.
    let character: Outfit.Character?

    @State private var searchText = ""
    @State private var onlyCharacter = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Computed once per update and shared by the rows below.
        let matches = ClothingItem.matching(items, slot: slot, character: characterFilter, query: searchText)

        List {
            Section {
                if let character {
                    Toggle("Only \(character.displayName)'s items", isOn: $onlyCharacter)
                }

                // A name typed earlier that isn't one of the items (e.g. "Bucket hat").
                if !selection.isEmpty, !isListed(selection), searchText.isEmpty {
                    row(title: selection, subtitle: "Current item", isSelected: true) { choose(selection) }
                }

                if let typed = typedName, !isListed(typed) {
                    row(title: "Use “\(typed)”", subtitle: "Item not in the list", isSelected: false) {
                        choose(typed)
                    }
                }

                if items.isEmpty {
                    Label("Item list unavailable. Type a name in the search field to use it.", systemImage: "tshirt")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .viceCityRowBackground()

            if !matches.isEmpty {
                Section {
                    ForEach(matches) { item in
                        row(title: item.name, subtitle: subtitle(for: item), isSelected: item.name == selection) {
                            choose(item.name)
                        }
                    }
                } header: {
                    Text("\(matches.count) \(slot.displayName.lowercased()) items")
                }
                .viceCityRowBackground()
            }
        }
        .viceCityListBackground()
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search \(slot.displayName.lowercased())")
        .navigationTitle(slot.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The character to filter by: the outfit's, unless the user turned the toggle off.
    private var characterFilter: Outfit.Character? {
        onlyCharacter ? character : nil
    }

    // MARK: - Rows

    private func row(title: String, subtitle: String?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                }
            }
            .contentShape(Rectangle())
        }
        .tint(.primary)
    }

    /// "Lucia · Unconfirmed name", leaving out what isn't useful here.
    private func subtitle(for item: ClothingItem) -> String? {
        var parts: [String] = []
        if characterFilter == nil { parts.append(item.character.displayName) }
        if item.isUnconfirmed { parts.append("Unconfirmed name") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func choose(_ name: String) {
        selection = name
        dismiss()
    }

    /// The search text, trimmed; nil when empty.
    private var typedName: String? {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func isListed(_ name: String) -> Bool {
        items.contains { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
    }
}

#Preview {
    @Previewable @State var name = "Hawaiian Shirt (Blue Tropical Huts)"
    NavigationStack {
        ItemPickerView(selection: $name, items: ClothingItem.samples, slot: .top, character: .jason)
    }
    .preferredColorScheme(.dark)
}
