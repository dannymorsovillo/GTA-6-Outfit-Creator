//
//  CustomOutfitEditorView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

/// Edits a copy of an outfit. Nothing is stored until the user taps Save,
/// so Cancel simply throws the copy away.
struct CustomOutfitEditorView: View {
    let isNew: Bool
    /// Stores offered by the store picker. May be empty (not loaded yet, or offline).
    let stores: [ClothingStore]
    /// Items offered by the item picker. May be empty (not loaded yet).
    let items: [ClothingItem]
    /// Returns true if the outfit was saved; the sheet only closes then.
    let onSave: (CustomOutfit) -> Bool

    @State private var draft: CustomOutfit
    /// Which picker is open, and for which piece; non-nil pushes that picker.
    @State private var route: Route?
    @Environment(\.dismiss) private var dismiss

    private enum Route: Hashable {
        case item(OutfitPiece.ID)
        case store(OutfitPiece.ID)
    }

    init(
        outfit: CustomOutfit,
        isNew: Bool,
        stores: [ClothingStore] = [],
        items: [ClothingItem] = [],
        onSave: @escaping (CustomOutfit) -> Bool
    ) {
        _draft = State(initialValue: outfit)
        self.isNew = isNew
        self.stores = stores
        self.items = items
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Outfit name", text: $draft.name)
                    Picker("Character", selection: $draft.character) {
                        Text("Any").tag(Outfit.Character?.none)
                        ForEach(Outfit.Character.allCases, id: \.self) { character in
                            Text(character.displayName).tag(Optional(character))
                        }
                    }
                }
                .viceCityRowBackground()

                Section("Pieces") {
                    ForEach($draft.pieces) { $piece in
                        PieceEditor(
                            piece: $piece,
                            onPickItem: { route = .item(piece.id) },
                            onPickStore: { route = .store(piece.id) }
                        )
                    }
                    .onDelete { offsets in
                        withAnimation(.viceCity) { draft.pieces.remove(atOffsets: offsets) }
                    }
                    .onMove { draft.pieces.move(fromOffsets: $0, toOffset: $1) }

                    Button("Add piece", systemImage: "plus.circle.fill") {
                        // Same animation as the favorites filter, so the new row slides in.
                        withAnimation(.viceCity) {
                            draft.pieces.append(OutfitPiece(slot: nextSlot))
                        }
                    }
                    // A small bounce on the icon, like the hearts' symbol animations.
                    .symbolEffect(.bounce, value: draft.pieces.count)
                }
                .viceCityRowBackground()

                Section("Notes") {
                    TextField("Where to wear it, what to change…", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...8)
                }
                .viceCityRowBackground()
            }
            .viceCityListBackground()
            .navigationDestination(item: $route) { route in
                switch route {
                case .item(let pieceID):
                    ItemPickerView(
                        selection: binding(\.name, of: pieceID),
                        items: items,
                        slot: draft.pieces.first { $0.id == pieceID }?.slot ?? .top,
                        character: draft.character
                    )
                case .store(let pieceID):
                    StorePickerView(selection: binding(\.store, of: pieceID), stores: stores)
                }
            }
            .navigationTitle(isNew ? "New Outfit" : "Edit Outfit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if onSave(draft) { dismiss() }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(ViceCityGradient.accent)
                    .disabled(!draft.isValid)
                }
            }
        }
    }

    /// Reads and writes one text field (name or store) of the piece with this id.
    /// Looked up by id (not index) so it stays correct if pieces are reordered or deleted meanwhile.
    private func binding(_ field: WritableKeyPath<OutfitPiece, String>, of pieceID: OutfitPiece.ID) -> Binding<String> {
        Binding(
            get: { draft.pieces.first { $0.id == pieceID }?[keyPath: field] ?? "" },
            set: { newValue in
                guard let index = draft.pieces.firstIndex(where: { $0.id == pieceID }) else { return }
                draft.pieces[index][keyPath: field] = newValue
            }
        )
    }

    /// Suggests the first slot the outfit doesn't have yet.
    private var nextSlot: OutfitPiece.Slot {
        let used = Set(draft.pieces.map(\.slot))
        return OutfitPiece.Slot.allCases.first { !used.contains($0) } ?? .accessory
    }
}

private struct PieceEditor: View {
    @Binding var piece: OutfitPiece
    let onPickItem: () -> Void
    let onPickStore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Slot", selection: $piece.slot) {
                ForEach(OutfitPiece.Slot.allCases) { slot in
                    Label(slot.displayName, systemImage: slot.systemImage).tag(slot)
                }
            }
            PickerLine(title: "Item", value: piece.name, placeholder: "Choose", action: onPickItem)
            PickerLine(title: "Store", value: piece.store, placeholder: "None", action: onPickStore)
        }
        .padding(.vertical, 4)
    }
}

/// "Title ........ value ›": one tappable line inside a piece's row that opens a picker.
private struct PickerLine: View {
    let title: String
    let value: String
    let placeholder: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Text(value.isEmpty ? placeholder : value)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        // Borderless so only this line opens its picker, not the whole row
        // (the row also holds the slot picker and the other line).
        .buttonStyle(.borderless)
        .tint(.primary)
    }
}

#Preview("New") {
    CustomOutfitEditorView(outfit: CustomOutfit(), isNew: true) { _ in true }
}

#Preview("Edit") {
    CustomOutfitEditorView(
        outfit: CustomOutfit.samples[0],
        isNew: false,
        stores: ClothingStore.samples,
        items: ClothingItem.samples
    ) { _ in true }
}
