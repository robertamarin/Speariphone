//
//  RootView.swift
//  Speariphone
//
//  The app shell: gates onboarding on first launch, then hosts the four
//  primary tabs behind a custom floating glass tab bar.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false
    @State private var selection: Tab = .explore

    enum Tab: Hashable, CaseIterable {
        case explore, sites, forecast, cameras, saved
        var title: String {
            switch self {
            case .explore:  return "Explore"
            case .sites:    return "Sites"
            case .forecast: return "Forecast"
            case .cameras:  return "Cameras"
            case .saved:    return "Saved"
            }
        }
        var systemImage: String {
            switch self {
            case .explore:  return "map.fill"
            case .sites:    return "list.star"
            case .forecast: return "chart.line.uptrend.xyaxis"
            case .cameras:  return "video.fill"
            case .saved:    return "heart.fill"
            }
        }
    }

    var body: some View {
        ZStack {
            if !hasOnboarded {
                OnboardingView(hasOnboarded: $hasOnboarded)
                    .transition(.asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .scale(scale: 1.05))))
            } else {
                mainShell
                    .transition(.opacity)
            }
        }
        .animation(Theme.Motion.expressive, value: hasOnboarded)
        .task {
            // Kick off a background refresh the moment the app opens.
            await conditions.refreshAll()
        }
    }

    private var mainShell: some View {
        ZStack(alignment: .bottom) {
            // Active tab content.
            Group {
                switch selection {
                case .explore:
                    NavigationStack { ExploreMapView() }
                case .sites:
                    NavigationStack { SitesListView() }
                case .forecast:
                    NavigationStack { ForecastOverviewView() }
                case .cameras:
                    NavigationStack { CamerasView() }
                case .saved:
                    NavigationStack { FavoritesView() }
                }
            }
            .transition(.opacity)
            .id(selection)

            // Floating glass tab bar.
            GlassTabBar(
                selection: $selection,
                items: Tab.allCases.map { tab in
                    GlassTabBar.TabItem(
                        id: tab,
                        title: tab.title,
                        systemImage: tab.systemImage)
                })
        }
    }
}
