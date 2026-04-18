//
//  SpeariphoneApp.swift
//  Speariphone
//
//  California Dive Conditions — real-time visibility, fish probability,
//  and spearfishing forecasts for 33 dive sites.
//

import SwiftUI

@main
struct SpeariphoneApp: App {
    @StateObject private var conditionsStore = ConditionsStore()
    @StateObject private var favoritesStore = FavoritesStore()

    init() {
        // Global UIKit appearance for a consistent deep-ocean look.
        Theme.configureGlobalAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(conditionsStore)
                .environmentObject(favoritesStore)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
