//
//  RootView.swift
//  Speariphone
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @State private var selection: Tab = .explore

    enum Tab: Hashable { case explore, sites, forecast, saved }

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                ExploreMapView()
            }
            .tabItem { Label("Explore", systemImage: "map.fill") }
            .tag(Tab.explore)

            NavigationStack {
                SitesListView()
            }
            .tabItem { Label("Sites", systemImage: "list.star") }
            .tag(Tab.sites)

            NavigationStack {
                ForecastOverviewView()
            }
            .tabItem { Label("Forecast", systemImage: "chart.line.uptrend.xyaxis") }
            .tag(Tab.forecast)

            NavigationStack {
                FavoritesView()
            }
            .tabItem { Label("Saved", systemImage: "heart.fill") }
            .tag(Tab.saved)
        }
        .task {
            // Initial refresh in background for popular sites.
            await conditions.refreshAll()
        }
    }
}
