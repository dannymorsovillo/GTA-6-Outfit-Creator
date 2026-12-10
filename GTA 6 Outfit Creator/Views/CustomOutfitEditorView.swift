//
//  CustomOutfitEditorView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

/// Edits a copy of an outfit. Nothing is stored until the user taps Save,
/// so Cancel simply throws the copy away.
struct CustomOutfitEditorView: View {
    let isNew: Bool
    /// Returns true if the outfit was saved; the sheet only closes then.
    let onSave: (CustomOutfit) -> Bool

    @State private var draft: CustomOutfit
    @Environment(\.dismiss) private var dismiss

    init(outfit: CustomOutfit, isNew: Bool, onSave: @escaping (CustomOutfit) -> Bool) {
        _draft = State(initialValue: outfit)
        self.isNew = isNew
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
                        PieceEditor(piece: $piece)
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
                    .disabled(!draft.isValid)
                }
            }
        }
    }

    /// Suggests the first slot the outfit doesn't have yet.
    private var nextSlot: OutfitPiece.Slot {
        let used = Set(draft.pieces.map(\.slot))
        return OutfitPiece.Slot.allCases.first { !used.contains($0) } ?? .accessory
    }
}

private struct PieceEditor: View {
    @Binding var piece: OutfitPiece

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Slot", selection: $piece.slot) {
                ForEach(OutfitPiece.Slot.allCases) { slot in
                    Label(slot.displayName, systemImage: slot.systemImage).tag(slot)
                }
            }
            TextField("Item (e.g. Cuban shirt)", text: $piece.name)
            TextField("Store (optional)", text: $piece.store)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

#Preview("New") {
    CustomOutfitEditorView(outfit: CustomOutfit(), isNew: true) { _ in true }
}

#Preview("Edit") {
    CustomOutfitEditorView(outfit: CustomOutfit.samples[0], isNew: false) { _ in true }
}
