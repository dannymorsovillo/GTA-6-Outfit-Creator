//
//  StorePickerView.swift
//  GTA 6 Outfit Creator
//
//  Searchable list of Leonida's clothing stores for a custom outfit's piece.
//  Writes the chosen store's name, so pieces stay plain text and old outfits
//  with typed store names keep working. A name typed in the search field can
//  also be used as-is, for stores the API doesn't list (or when it's offline).
//

import SwiftUI

struct StorePickerView: View {
    @Binding var selection: String
    let stores: [ClothingStore]

    @State private var searchText = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                row(title: "None", subtitle: nil, isSelected: selection.isEmpty) { choose("") }

                // A store typed earlier (or picked when offline) that isn't in the list.
                if !selection.isEmpty, !isListed(selection), searchText.isEmpty {
                    row(title: selection, subtitle: "Current store", isSelected: true) { choose(selection) }
                }

                // Lets the user keep a name the list doesn't have.
                if let typed = typedName, !isListed(typed) {
                    row(title: "Use “\(typed)”", subtitle: "Store not in the list", isSelected: false) {
                        choose(typed)
                    }
                }
            }
            .viceCityRowBackground()

            if stores.isEmpty {
                Section {
                    Label("Store list unavailable. Type a store name in the search field to use it.", systemImage: "bag")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .viceCityRowBackground()
            }

            ForEach(groups) { group in
                Section(group.kind) {
                    ForEach(group.stores) { store in
                        row(title: store.name, subtitle: details(for: store), isSelected: store.name == selection) {
                            choose(store.name)
                        }
                    }
                }
                .viceCityRowBackground()
            }
        }
        .viceCityListBackground()
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search stores")
        .navigationTitle("Store")
        .navigationBarTitleDisplayMode(.inline)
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

    /// "Downtown, Ocean Beach · $22–360"
    private func details(for store: ClothingStore) -> String? {
        var parts: [String] = []
        if !store.branches.isEmpty {
            parts.append(store.branches.joined(separator: ", "))
        }
        if let price = store.priceRange {
            parts.append("$\(price.lowerBound)–\(price.upperBound)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func choose(_ name: String) {
        selection = name
        dismiss()
    }

    // MARK: - Filtering and grouping

    /// The search text, trimmed; nil when empty.
    private var typedName: String? {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func isListed(_ name: String) -> Bool {
        stores.contains { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
    }

    private struct StoreGroup: Identifiable {
        let kind: String
        let stores: [ClothingStore]
        var id: String { kind }
    }

    /// Stores matching the search (by name, kind or branch), grouped by kind, groups A–Z.
    private var groups: [StoreGroup] {
        let matching = stores.filter { store in
            guard let query = typedName else { return true }
            return store.name.localizedCaseInsensitiveContains(query)
                || (store.kind?.localizedCaseInsensitiveContains(query) ?? false)
                || store.branches.contains { $0.localizedCaseInsensitiveContains(query) }
        }
        let grouped = Dictionary(grouping: matching) { $0.kind ?? "Other" }
        return grouped
            .map { StoreGroup(kind: $0.key, stores: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.kind < $1.kind }
    }
}

#Preview {
    @Previewable @State var store = "Alpha Sports"
    NavigationStack {
        StorePickerView(selection: $store, stores: ClothingStore.samples)
    }
    .preferredColorScheme(.dark)
}
