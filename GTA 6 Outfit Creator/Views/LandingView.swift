//
//  LandingView.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
//

import SwiftUI

struct LandingView: View {
    /// Owned by the App and passed in. @Bindable (instead of a plain `let`) because
    /// the favorites toggle writes back to `showFavoritesOnly`.
    @Bindable var viewModel: LandingViewModel

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .viceCityListBackground()
                .navigationTitle(viewModel.showFavoritesOnly ? "Favorites" : "Outfits")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        // `.animation` on the binding animates everything this toggle changes:
                        // rows sliding out/in, and the list ↔ "No favorites" swap.
                        Toggle(isOn: $viewModel.showFavoritesOnly.animation(Self.switchAnimation)) {
                            Label("Favorites only", systemImage: viewModel.showFavoritesOnly ? "heart.fill" : "heart")
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .toggleStyle(.button)
                    }
                }
                .task { await viewModel.loadOutfits() }
                .refreshable { await viewModel.refresh() }
                .errorAlert($viewModel.errorMessage)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't load outfits", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try again") { Task { await viewModel.loadOutfits() } }
            }
        case .loaded:
            if viewModel.visibleOutfits.isEmpty && viewModel.showFavoritesOnly {
                ContentUnavailableView(
                    "No favorites yet",
                    systemImage: "heart",
                    description: Text("Tap the heart on an outfit to save it here.")
                )
                .transition(Self.screenTransition)
            } else {
                List(viewModel.visibleOutfits) { outfit in
                    OutfitRow(
                        outfit: outfit,
                        isFavorite: viewModel.isFavorite(outfit),
                        // Animated so un-favoriting while in Favorites slides the row out.
                        onToggleFavorite: { withAnimation(Self.switchAnimation) { viewModel.toggleFavorite(outfit) } }
                    )
                    .viceCityRowBackground()
                }
                .transition(Self.screenTransition)
                .safeAreaInset(edge: .bottom) {
                    // The API's terms ask for a visible credit and link.
                    Link("Outfit data: vice-city.app", destination: URL(string: "https://vice-city.app")!)
                        .font(.footnote.weight(.semibold))
                        .tint(.white)
                        .padding(.vertical, 8)
                }
            }
        }
    }

    private static let switchAnimation = Animation.snappy(duration: 0.35)

    /// Used when the whole list is swapped for the empty state (or back).
    private static let screenTransition = AnyTransition.opacity
        .combined(with: .scale(scale: 0.96))
        .combined(with: .offset(y: 12))
}

private struct OutfitRow: View {
    let outfit: Outfit
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: outfit.thumbnailURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "tshirt")
                    .foregroundStyle(.secondary)
            }
            .frame(width: 56, height: 56)
            .background(.quaternary)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(outfit.name).font(.headline)
                if !outfit.description.isEmpty {
                    Text(outfit.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                HStack {
                    if let character = outfit.character {
                        Text(character.displayName)
                    }
                    if let store = outfit.storeName {
                        Text(store)
                    }
                    if let price = outfit.priceRange {
                        Text(price.lowerBound == price.upperBound
                             ? "$\(price.lowerBound)"
                             : "$\(price.lowerBound)–\(price.upperBound)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            }

            Spacer(minLength: 0)

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(isFavorite ? .pink : .secondary)
                    .font(.title3)
            }
            // Borderless so tapping the heart doesn't also "tap" the whole row.
            .buttonStyle(.borderless)
            .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
        }
    }
}

#Preview("Loaded") {
    LandingView(viewModel: LandingViewModel(
        repository: MockOutfitRepository(),
        favorites: InMemoryFavoritesRepository(ids: ["outfit.big-shots-tactical-gear"])
    ))
}

#Preview("Error") {
    LandingView(viewModel: LandingViewModel(
        repository: MockOutfitRepository(error: ViceCityAPIError.rateLimited),
        favorites: InMemoryFavoritesRepository()
    ))
}
