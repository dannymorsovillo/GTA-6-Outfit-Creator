//
//  OutfitDetailView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

/// Full details of one catalog outfit, opened by tapping its card.
struct OutfitDetailView: View {
    let outfit: Outfit
    /// Shared with the catalog so favoriting here updates the card too.
    let viewModel: LandingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                photo
                header
                if !outfit.description.isEmpty {
                    Text(outfit.description)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.9))
                }
                detailsCard
                if let pageURL {
                    Link(destination: pageURL) {
                        Label("View on vice-city.app", systemImage: "safari")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .tint(.white)
                }
            }
            .padding()
        }
        .viceCityListBackground()
        .navigationTitle(outfit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                let isFavorite = viewModel.isFavorite(outfit)
                Button {
                    withAnimation(.viceCity) { viewModel.toggleFavorite(outfit) }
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

    private var photo: some View {
        VStack(alignment: .trailing, spacing: 6) {
            // Same fixed-shape trick as the card: a 4:3 frame the photo fills and is clipped to.
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    AsyncImage(url: outfit.imageURL ?? outfit.thumbnailURL) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            placeholder
                        default:
                            ProgressView()
                        }
                    }
                }
                .background(.black.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 20))

            // The API's terms ask for the photo credit next to the photo.
            if let credit = outfit.imageCredit, !credit.isEmpty {
                Text("Photo: \(credit)")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
    }

    private var placeholder: some View {
        Image(systemName: "tshirt")
            .font(.system(size: 56))
            .foregroundStyle(.white.opacity(0.6))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(outfit.name)
                .font(.largeTitle.bold())
            if let price = priceText {
                Text(price)
                    .font(.title2.weight(.semibold))
                    .viceCityGradient(.foreground)
            }
        }
        .foregroundStyle(.white)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            let rows = detailRows
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack {
                    Label(row.title, systemImage: row.icon)
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text(row.value)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.trailing)
                }
                .padding(.vertical, 12)
                if index < rows.count - 1 {
                    Divider().overlay(.white.opacity(0.2))
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .viceCityCardBackground(cornerRadius: 20)
    }

    // MARK: - Derived values

    private struct DetailRow {
        let title: String
        let icon: String
        let value: String
    }

    /// Only the facts this outfit actually has.
    private var detailRows: [DetailRow] {
        var rows: [DetailRow] = []
        if let character = outfit.character {
            rows.append(DetailRow(title: "Character", icon: "person.fill", value: character.displayName))
        }
        if let style = outfit.style, !style.isEmpty {
            rows.append(DetailRow(title: "Style", icon: "sparkles", value: style.capitalized))
        }
        if let store = outfit.storeName, !store.isEmpty {
            rows.append(DetailRow(title: "Store", icon: "bag.fill", value: store))
        }
        if let price = priceText {
            rows.append(DetailRow(title: "Price", icon: "dollarsign.circle.fill", value: price))
        }
        if rows.isEmpty {
            rows.append(DetailRow(title: "Details", icon: "info.circle", value: "Not listed yet"))
        }
        return rows
    }

    private var priceText: String? {
        guard let price = outfit.priceRange else { return nil }
        return price.lowerBound == price.upperBound
            ? "$\(price.lowerBound)"
            : "$\(price.lowerBound)–\(price.upperBound)"
    }

    /// The outfit's page on vice-city.app: ids look like "outfit.bargain-world-ensemble".
    private var pageURL: URL? {
        guard outfit.id.hasPrefix("outfit.") else { return nil }
        let slug = outfit.id.dropFirst("outfit.".count)
        return URL(string: "https://vice-city.app/outfits/\(slug)")
    }
}

#Preview {
    NavigationStack {
        OutfitDetailView(
            outfit: Outfit.samples[1],
            viewModel: LandingViewModel(
                repository: MockOutfitRepository(),
                favorites: InMemoryFavoritesRepository()
            )
        )
    }
    .preferredColorScheme(.dark)
}
