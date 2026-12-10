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
    }
}

#Preview {
    RootView(
        landingViewModel: LandingViewModel(
            repository: MockOutfitRepository(),
            favorites: InMemoryFavoritesRepository()
        ),
        customOutfitsViewModel: CustomOutfitsViewModel(
            repository: InMemoryCustomOutfitRepository(outfits: CustomOutfit.samples)
        )
    )
}
