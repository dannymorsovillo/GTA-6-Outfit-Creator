//
//  CustomOutfitsView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

struct CustomOutfitsView: View {
    @Bindable var viewModel: CustomOutfitsViewModel

    /// The outfit open in the editor sheet (a new blank one, or a copy of an existing one).
    @State private var editing: EditorItem?

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.outfits.isEmpty {
                    ContentUnavailableView {
                        Label("No custom outfits", systemImage: "tshirt")
                    } description: {
                        Text("Mix pieces from different stores into your own looks.")
                    } actions: {
                        Button("Create an outfit") { editing = EditorItem(outfit: CustomOutfit(), isNew: true) }
                            .buttonStyle(.glassProminent)
                            // The app tint is white, which would make a white-on-white button.
                            .tint(ViceCityGradient.accent)
                    }
                } else {
                    List {
                        ForEach(viewModel.outfits) { outfit in
                            Button {
                                editing = EditorItem(outfit: outfit, isNew: false)
                            } label: {
                                CustomOutfitRow(outfit: outfit)
                            }
                            .tint(.primary)
                            .viceCityCardBackground()
                        }
                        .onDelete { offsets in
                            offsets.map { viewModel.outfits[$0] }.forEach(viewModel.delete)
                        }
                    }
                    .listRowSpacing(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .viceCityListBackground()
            .navigationTitle("My Outfits")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New outfit", systemImage: "plus") {
                        editing = EditorItem(outfit: CustomOutfit(), isNew: true)
                    }
                }
            }
            .sheet(item: $editing) { item in
                // Reads viewModel.stores here, so an open editor gets the list once it loads.
                CustomOutfitEditorView(
                    outfit: item.outfit,
                    isNew: item.isNew,
                    stores: viewModel.stores,
                    items: viewModel.clothingItems
                ) { saved in
                    viewModel.save(saved)
                }
            }
            .onAppear { viewModel.load() }
            // Fetched ahead of time so the store picker is ready when the editor opens.
            .task {
                await viewModel.loadClothingItems()
                await viewModel.loadStores()
            }
            .errorAlert($viewModel.errorMessage)
        }
    }

    private struct EditorItem: Identifiable {
        let outfit: CustomOutfit
        let isNew: Bool
        var id: UUID { outfit.id }
    }
}

private struct CustomOutfitRow: View {
    let outfit: CustomOutfit

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(outfit.name).font(.headline)
            if !outfit.pieces.isEmpty {
                Text(outfit.pieces.map(\.name).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
            }
            HStack {
                if let character = outfit.character {
                    Text(character.displayName)
                }
                Text("\(outfit.pieces.count) piece\(outfit.pieces.count == 1 ? "" : "s")")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.vertical, 2)
        // A soft shadow keeps white text readable on the bright pink/orange.
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
    }
}

#Preview("With outfits") {
    CustomOutfitsView(viewModel: CustomOutfitsViewModel(
        repository: InMemoryCustomOutfitRepository(outfits: CustomOutfit.samples),
        stores: MockClothingStoreRepository(),
        items: MockClothingItemRepository()
    ))
}

#Preview("Empty") {
    CustomOutfitsView(viewModel: CustomOutfitsViewModel(repository: InMemoryCustomOutfitRepository()))
}
