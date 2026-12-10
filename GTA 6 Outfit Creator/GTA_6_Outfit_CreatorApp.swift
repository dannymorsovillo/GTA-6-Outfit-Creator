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

        let catalog = CachedOutfitRepository(
            remote: ViceCityOutfitRepository.fromBundle(),
            cache: .standard
        )

        _landingViewModel = State(initialValue: LandingViewModel(
            repository: catalog,
            favorites: SwiftDataFavoritesRepository(context: context)
        ))
        _customOutfitsViewModel = State(initialValue: CustomOutfitsViewModel(
            repository: SwiftDataCustomOutfitRepository(context: context)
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
