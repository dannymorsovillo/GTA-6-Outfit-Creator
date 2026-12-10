//
//  RootView.swift
//  GTA 6 Outfit Creator
//

import SwiftUI

struct RootView: View {
    let landingViewModel: LandingViewModel
    let customOutfitsViewModel: CustomOutfitsViewModel

    var body: some View {
        TabView {
            Tab("Catalog", systemImage: "tshirt") {
                LandingView(viewModel: landingViewModel)
            }
            Tab("My Outfits", systemImage: "person.crop.rectangle.stack") {
                CustomOutfitsView(viewModel: customOutfitsViewModel)
            }
        }
        // The neon gradient is designed for light text, so the app is always dark,
        // and white is the only tint that reads well on every part of the gradient.
        .preferredColorScheme(.dark)
        .tint(.white)
    }
}

#Preview {
    RootView(
        landingViewModel: LandingViewModel(
            repository: MockOutfitRepository(),
            favorites: InMemoryFavoritesRepository(),
            items: MockClothingItemRepository()
        ),
        customOutfitsViewModel: CustomOutfitsViewModel(
            repository: InMemoryCustomOutfitRepository(outfits: CustomOutfit.samples)
        )
    )
}
