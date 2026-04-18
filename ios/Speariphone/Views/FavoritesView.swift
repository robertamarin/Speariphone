//
//  FavoritesView.swift
//  Speariphone
//

import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var conditions: ConditionsStore

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            if favorites.favoriteSites.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(favorites.favoriteSites) { site in
                            NavigationLink(value: site) {
                                SiteRowCard(site: site)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                        }
                        Color.clear.frame(height: 40)
                    }
                    .padding(.vertical, 8)
                }
                .refreshable { await conditions.refreshAll(force: true) }
            }
        }
        .navigationTitle("Saved Spots")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: DiveSite.self) { site in
            SiteDetailView(site: site)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.slash.fill")
                .font(.system(size: 42))
                .foregroundStyle(Theme.textTertiary)
            Text("No saved spots yet")
                .font(Theme.title(20))
                .foregroundStyle(Theme.textPrimary)
            Text("Tap the heart on any dive site to keep it in your quick access list.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
}
