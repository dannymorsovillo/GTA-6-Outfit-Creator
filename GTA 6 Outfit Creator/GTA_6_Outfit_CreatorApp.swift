//
//  GTA_6_Outfit_CreatorApp.swift
//  GTA 6 Outfit Creator
//
//  Created by Danny Morsovillo on 12/9/26.
//

import SwiftData
import SwiftUI

@main
struct GTA_6_Outfit_CreatorApp: App {

    // Own View Models. @State keeps @Observable instances alive for the app's lifetime.
    @State private var landingViewModel: LandingViewModel
    @State private var customOutfitsViewModel: CustomOutfitsViewModel

    /// On-device database for favorites and custom outfits. No accounts, no server.
    private let modelContainer: ModelContainer

    /// The one place that picks concrete implementations for every repository.
    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: Schema(UserDataSchema.models))
        } catch {
            fatalError("Couldn't open the on-device database: \(error)")
        }
        modelContainer = container
        let context = container.mainContext

        let api = ViceCityClient.fromBundle()
        let catalog = CachedOutfitRepository(
            remote: ViceCityOutfitRepository(client: api),
            cache: .standard
        )
        let stores = CachedClothingStoreRepository.standard(
            remote: ViceCityClothingStoreRepository(client: api)
        )
        // Single clothing items from the bundled gta6-hash-database file, shared by
        // the catalog and the outfit editor's item picker.
        let items = MemoryCachedClothingItemRepository(source: BundledClothingItemRepository())

        _landingViewModel = State(initialValue: LandingViewModel(
            repository: catalog,
            favorites: SwiftDataFavoritesRepository(context: context),
            items: items
        ))
        _customOutfitsViewModel = State(initialValue: CustomOutfitsViewModel(
            repository: SwiftDataCustomOutfitRepository(context: context),
            stores: stores,
            items: items
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                landingViewModel: landingViewModel,
                customOutfitsViewModel: customOutfitsViewModel
            )
        }
    }
}
