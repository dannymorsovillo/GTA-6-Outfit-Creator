//
//  LandingView.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
//
//  The catalog. A segmented control switches between:
//    • Items: single clothing pieces (bundled gta6-hash-database list)
//    • Outfits: full outfits (vice-city.app API)
//  Both use the same card rows, search, favorites and zoom into a detail screen.
//

import SwiftUI

struct LandingView: View {
    /// Owned by the App and passed in. @Bindable (instead of a plain `let`) because
    /// the section picker, search, filters and favorites toggle write back to it.
    @Bindable var viewModel: LandingViewModel
    /// Links each card to its detail screen for the zoom transition.
    @Namespace private var cardTransition

    var body: some View {
        NavigationStack {
            ZStack {
                // Items always sit to the left and Outfits to the right, so switching
                // slides the lists sideways in the same direction as the control.
                // Each section gets its own container, so this slide is the only transition
                // used when sections switch; the lists' own transitions (empty states,
                // favorites) only run inside a section.
                switch viewModel.section {
                case .items:
                    ZStack { itemsContent }
                        .transition(.move(edge: .leading).combined(with: .opacity))
                case .outfits:
                    ZStack { outfitsContent }
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // A bar (not a plain inset): the lists scroll under it with the iOS 26 blur and
            // fade, like they do under the navigation bar, instead of showing through it.
            .safeAreaBar(edge: .top) { sectionPicker }
            .viceCityListBackground()
            .navigationTitle(viewModel.showFavoritesOnly ? "Favorites" : "Catalog")
            // Fixed-height bars. With a large title and a search field that hides on scroll,
            // three things changed height at the top of the list (title, search field and
            // the section bar's position), and the scroll position kept readjusting to them,
            // which made the list jitter at the top. Inline title + always-shown search
            // keep the top steady.
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: searchPrompt
            )
            .toolbar {
                if viewModel.section == .items {
                    ToolbarItem(placement: .topBarTrailing) { itemFilterMenu }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // `.animation` on the binding animates everything this toggle changes:
                    // rows sliding out/in, and the list ↔ "No favorites" swap.
                    Toggle(isOn: $viewModel.showFavoritesOnly.animation(.viceCity)) {
                        Label("Favorites only", systemImage: viewModel.showFavoritesOnly ? "heart.fill" : "heart")
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .toggleStyle(.button)
                }
            }
            // Each detail screen grows out of the tapped card, and shrinks back into it.
            .navigationDestination(for: Outfit.self) { outfit in
                OutfitDetailView(outfit: outfit, viewModel: viewModel)
                    .navigationTransition(.zoom(sourceID: outfit.id, in: cardTransition))
            }
            .navigationDestination(for: ClothingItem.self) { item in
                ItemDetailView(item: item, viewModel: viewModel)
                    .navigationTransition(.zoom(sourceID: item.id, in: cardTransition))
            }
            .task { await viewModel.load() }
            .errorAlert($viewModel.errorMessage)
        }
    }

    // MARK: - Top bar

    private var sectionPicker: some View {
        Picker("Catalog", selection: $viewModel.section.animation(Self.sectionAnimation)) {
            ForEach(LandingViewModel.CatalogSection.allCases) { section in
                Text(section.title).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var searchPrompt: String {
        viewModel.section == .items ? "Search items" : "Search outfits"
    }

    /// Character and slot filters for the item list.
    private var itemFilterMenu: some View {
        Menu {
            Picker("Character", selection: $viewModel.characterFilter.animation(.viceCity)) {
                Text("Both characters").tag(Outfit.Character?.none)
                ForEach(Outfit.Character.allCases, id: \.self) { character in
                    Text(character.displayName).tag(Optional(character))
                }
            }
            Picker("Slot", selection: $viewModel.slotFilter.animation(.viceCity)) {
                Text("All slots").tag(OutfitPiece.Slot?.none)
                ForEach(OutfitPiece.Slot.allCases) { slot in
                    Label(slot.displayName, systemImage: slot.systemImage).tag(Optional(slot))
                }
            }
            if viewModel.hasItemFilters {
                Button("Clear filters", systemImage: "xmark.circle") {
                    withAnimation(.viceCity) { viewModel.clearItemFilters() }
                }
            }
        } label: {
            Label(
                "Filter",
                systemImage: viewModel.hasItemFilters
                    ? "line.3.horizontal.decrease.circle.fill"
                    : "line.3.horizontal.decrease.circle"
            )
        }
    }

    // MARK: - Items

    @ViewBuilder
    private var itemsContent: some View {
        let items = viewModel.visibleItems

        if !viewModel.itemsLoaded {
            ProgressView()
        } else if items.isEmpty {
            emptyState(
                favoritesMessage: "Tap the heart on an item to save it here.",
                showClearFilters: viewModel.hasItemFilters
            )
        } else {
            // List is lazy: of the 4,000+ items, only the rows on screen are created.
            List {
                Section {
                    ForEach(items) { item in
                        NavigationLink(value: item) {
                            ItemRow(
                                item: item,
                                isFavorite: viewModel.isFavorite(item),
                                onToggleFavorite: { withAnimation(.viceCity) { viewModel.toggleFavorite(item) } }
                            )
                        }
                        // The heart already sits at the trailing edge; a chevron would crowd it.
                        .navigationLinkIndicatorVisibility(.hidden)
                        .matchedTransitionSource(id: item.id, in: cardTransition)
                        .viceCityCardBackground()
                    }
                } header: {
                    Text("\(items.count) items")
                }
            }
            .listRowSpacing(12)
            .transition(Self.screenTransition)
        }
    }

    // MARK: - Outfits

    @ViewBuilder
    private var outfitsContent: some View {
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
                    .buttonStyle(.glass)
            }
        case .loaded:
            let outfits = viewModel.visibleOutfits
            if outfits.isEmpty {
                emptyState(favoritesMessage: "Tap the heart on an outfit to save it here.", showClearFilters: false)
            } else {
                List {
                    Section {
                        ForEach(outfits) { outfit in
                            NavigationLink(value: outfit) {
                                OutfitRow(
                                    outfit: outfit,
                                    isFavorite: viewModel.isFavorite(outfit),
                                    onToggleFavorite: { withAnimation(.viceCity) { viewModel.toggleFavorite(outfit) } }
                                )
                            }
                            .navigationLinkIndicatorVisibility(.hidden)
                            .matchedTransitionSource(id: outfit.id, in: cardTransition)
                            .viceCityCardBackground()
                        }
                    } footer: {
                        // The API's terms ask for a visible credit and link.
                        CreditLink(title: "Outfit data: vice-city.app", url: URL(string: "https://vice-city.app")!)
                    }
                }
                .listRowSpacing(12)
                // Only outfits come from the network, so only they can be refreshed.
                .refreshable { await viewModel.refresh() }
                .transition(Self.screenTransition)
            }
        }
    }

    // MARK: - Shared pieces

    /// What to show when a section's list is empty: no favorites, no search results, or nothing left after filters.
    @ViewBuilder
    private func emptyState(favoritesMessage: String, showClearFilters: Bool) -> some View {
        Group {
            if !viewModel.searchText.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            } else if viewModel.showFavoritesOnly {
                ContentUnavailableView("No favorites yet", systemImage: "heart", description: Text(favoritesMessage))
            } else {
                ContentUnavailableView {
                    Label("Nothing here", systemImage: "tshirt")
                } description: {
                    Text("No items match these filters.")
                } actions: {
                    if showClearFilters {
                        Button("Clear filters") { withAnimation(.viceCity) { viewModel.clearItemFilters() } }
                            .buttonStyle(.glass)
                    }
                }
            }
        }
        .transition(Self.screenTransition)
    }

    /// The sideways slide between Items and Outfits: smooth (no bounce), so the two
    /// lists move together without overshooting.
    private static let sectionAnimation = Animation.smooth(duration: 0.3)

    /// Used when a list is swapped for its empty state (e.g. the favorites filter).
    private static let screenTransition = AnyTransition.opacity
        .combined(with: .scale(scale: 0.96))
        .combined(with: .offset(y: 12))
}

// MARK: - Rows

private struct OutfitRow: View {
    let outfit: Outfit
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        CatalogRow(isFavorite: isFavorite, onToggleFavorite: onToggleFavorite) {
            AsyncImage(url: outfit.thumbnailURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "tshirt")
                    .foregroundStyle(.white.opacity(0.6))
            }
        } text: {
            Text(outfit.name)
                .font(.headline)
            if !outfit.description.isEmpty {
                Text(outfit.description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
            }
            if !details.isEmpty {
                Text(details)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }
        }
    }

    /// "Jason · Big Shots · $86–96", skipping whatever the outfit doesn't have.
    private var details: String {
        var parts: [String] = []
        if let character = outfit.character { parts.append(character.displayName) }
        if let store = outfit.storeName { parts.append(store) }
        if let price = outfit.priceRange {
            parts.append(price.lowerBound == price.upperBound
                         ? "$\(price.lowerBound)"
                         : "$\(price.lowerBound)–\(price.upperBound)")
        }
        return parts.joined(separator: " · ")
    }
}

private struct ItemRow: View {
    let item: ClothingItem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        CatalogRow(isFavorite: isFavorite, onToggleFavorite: onToggleFavorite) {
            // No photos in this data, so the slot's symbol stands in.
            Image(systemName: item.slot.systemImage)
                .font(.title2)
                .foregroundStyle(.white.opacity(0.85))
        } text: {
            Text(item.baseName)
                .font(.headline)
            if let color = item.color {
                Text(color)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
            }
            Text(details)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
        }
    }

    /// "Lucia · Shoes" (+ "· Unconfirmed name" when the name is a guess).
    private var details: String {
        var parts = [item.character.displayName, item.slot.displayName]
        if item.isUnconfirmed { parts.append("Unconfirmed name") }
        return parts.joined(separator: " · ")
    }
}

/// The card layout both sections share: thumbnail, text, favorite heart.
private struct CatalogRow<Thumbnail: View, Content: View>: View {
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    @ViewBuilder let thumbnail: Thumbnail
    @ViewBuilder let text: Content

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: 64, height: 64)
                .background(.black.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                text
            }
            .foregroundStyle(.white)
            // A soft shadow keeps white text readable on the gradient.
            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)

            Spacer(minLength: 0)

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .contentTransition(.symbolEffect(.replace))
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
            }
            // A glass circle. A styled button in a List row handles its own taps,
            // so tapping the heart doesn't also open the details.
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
        }
        .padding(.vertical, 4)
    }
}

/// The data source credit under each list, as the sources' terms and license ask.
private struct CreditLink: View {
    let title: String
    let url: URL

    var body: some View {
        Link(title, destination: url)
            .font(.footnote.weight(.semibold))
            .tint(.white)
            .buttonStyle(.glass)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
    }
}

#Preview("Loaded") {
    LandingView(viewModel: LandingViewModel(
        repository: MockOutfitRepository(),
        favorites: InMemoryFavoritesRepository(ids: ["outfit.big-shots-tactical-gear"]),
        items: MockClothingItemRepository()
    ))
}

#Preview("Error") {
    LandingView(viewModel: LandingViewModel(
        repository: MockOutfitRepository(error: ViceCityAPIError.rateLimited),
        favorites: InMemoryFavoritesRepository()
    ))
}
