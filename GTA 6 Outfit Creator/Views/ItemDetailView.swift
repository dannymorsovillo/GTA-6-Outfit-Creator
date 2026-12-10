//
//  ItemDetailView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

/// Details of one clothing item (from the bundled gta6-hash-database list),
/// opened by tapping its card in the catalog.
struct ItemDetailView: View {
    let item: ClothingItem
    /// Shared with the catalog so favoriting here updates the card too,
    /// and so the other colors of this item can be listed.
    let viewModel: LandingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero
                header
                detailsCard
                if !otherColors.isEmpty {
                    otherColorsCard
                }
                if item.isUnconfirmed {
                    Label(
                        "This name was matched by pattern from the game's data, not read from it, so it may be wrong.",
                        systemImage: "questionmark.circle"
                    )
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))
                }
            }
            .padding()
        }
        .viceCityListBackground()
        .navigationTitle(item.baseName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                let isFavorite = viewModel.isFavorite(item)
                Button {
                    withAnimation(.viceCity) { viewModel.toggleFavorite(item) }
                } label: {
                    Label(
                        isFavorite ? "Remove from favorites" : "Add to favorites",
                        systemImage: isFavorite ? "heart.fill" : "heart"
                    )
                    .contentTransition(.symbolEffect(.replace))
                }
            }
        }
    }

    // MARK: - Sections

    /// No photos in this data, so a large slot symbol on the card gradient stands in.
    private var hero: some View {
        Color.clear
            .aspectRatio(4 / 3, contentMode: .fit)
            .overlay {
                Image(systemName: item.slot.systemImage)
                    .font(.system(size: 88, weight: .light))
                    .foregroundStyle(.white.opacity(0.9))
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
            }
            .viceCityCardBackground(cornerRadius: 20)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.baseName)
                .font(.largeTitle.bold())
            if let color = item.color {
                Text(color)
                    .font(.title3.weight(.semibold))
                    .viceCityGradient(.foreground)
            }
        }
        .foregroundStyle(.white)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            DetailLine(title: "Character", icon: "person.fill", value: item.character.displayName)
            Divider().overlay(.white.opacity(0.2))
            DetailLine(title: "Slot", icon: item.slot.systemImage, value: item.slot.displayName)
            Divider().overlay(.white.opacity(0.2))
            DetailLine(title: "Name", icon: "checkmark.seal", value: item.isUnconfirmed ? "Unconfirmed" : "From game data")
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .viceCityCardBackground(cornerRadius: 20)
    }

    /// The same item in its other colors, each opening its own detail screen.
    private var otherColorsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Other colors (\(otherColors.count))")
                .font(.headline)
                .foregroundStyle(.white)
            VStack(spacing: 0) {
                ForEach(otherColors) { variant in
                    NavigationLink(value: variant) {
                        HStack {
                            Text(variant.color ?? variant.name)
                            Spacer()
                            if viewModel.isFavorite(variant) {
                                Image(systemName: "heart.fill")
                            }
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if variant.id != otherColors.last?.id {
                        Divider().overlay(.white.opacity(0.2))
                    }
                }
            }
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .viceCityCardBackground(cornerRadius: 20)
        }
    }

    /// Same base name and character, different color.
    private var otherColors: [ClothingItem] {
        viewModel.items
            .filter { $0.id != item.id && $0.character == item.character && $0.baseName == item.baseName }
            .sorted { ($0.color ?? "") < ($1.color ?? "") }
    }
}

private struct DetailLine: View {
    let title: String
    let icon: String
    let value: String

    var body: some View {
        HStack {
            Label(title, systemImage: icon)
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    NavigationStack {
        ItemDetailView(
            item: ClothingItem.samples[0],
            viewModel: LandingViewModel(
                repository: MockOutfitRepository(),
                favorites: InMemoryFavoritesRepository(),
                items: MockClothingItemRepository()
            )
        )
    }
    .preferredColorScheme(.dark)
}
