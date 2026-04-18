//
//  ExploreMapView.swift
//  Speariphone
//

import SwiftUI
import MapKit

struct ExploreMapView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 35.5, longitude: -120.3),
            span: MKCoordinateSpan(latitudeDelta: 10.5, longitudeDelta: 10.5)
        )
    )
    @State private var selectedSite: DiveSite?
    @State private var regionFilter: DiveRegion?

    var filteredSites: [DiveSite] {
        guard let r = regionFilter else { return DiveSites.all }
        return DiveSites.all.filter { $0.region == r }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Map(position: $cameraPosition, selection: $selectedSite) {
                ForEach(filteredSites) { site in
                    Annotation(site.shortName, coordinate: site.coordinate) {
                        MapDotView(site: site,
                                   quality: conditions.conditions(for: site)?.quality)
                    }
                    .tag(site)
                }
            }
            .mapStyle(.hybrid(elevation: .realistic))
            .ignoresSafeArea()

            headerOverlay
        }
        .navigationBarHidden(true)
        .sheet(item: $selectedSite) { site in
            NavigationStack {
                SiteDetailView(site: site)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var headerOverlay: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SPEARO")
                        .font(Theme.label(12))
                        .tracking(4)
                        .foregroundStyle(Theme.brandTeal)
                    Text("California Dive Conditions")
                        .font(Theme.title(18))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                Button {
                    Task { await conditions.refreshAll(force: true) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Theme.accentGradient, in: Circle())
                        .shadow(color: Theme.brandTeal.opacity(0.35), radius: 12, y: 4)
                }
            }
            .padding(.horizontal, 18)

            RegionFilterBar(selected: $regionFilter)
        }
        .padding(.top, 8)
        .background(
            LinearGradient(colors: [Theme.oceanDeep.opacity(0.95), .clear],
                           startPoint: .top, endPoint: .bottom)
            .frame(height: 180)
            .ignoresSafeArea(edges: .top),
            alignment: .top
        )
    }
}

// MARK: - Map dot annotation

struct MapDotView: View {
    let site: DiveSite
    let quality: DiveQuality?

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: site.region.color).opacity(0.25))
                .frame(width: 38, height: 38)
                .blur(radius: 6)

            Circle()
                .stroke(Color.white.opacity(0.85), lineWidth: 2)
                .background(
                    Circle().fill(dotFill)
                )
                .frame(width: 22, height: 22)
                .shadow(color: .black.opacity(0.5), radius: 6, y: 2)
        }
    }

    private var dotFill: Color {
        if let q = quality { return Color(hex: q.hex) }
        return Color(hex: site.region.color)
    }
}

// MARK: - Region filter bar

struct RegionFilterBar: View {
    @Binding var selected: DiveRegion?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(label: "All",
                     color: Theme.brandTeal,
                     isSelected: selected == nil) {
                    selected = nil
                }
                ForEach(DiveRegion.allCases, id: \.self) { region in
                    chip(label: region.rawValue,
                         color: Color(hex: region.color),
                         isSelected: selected == region) {
                        selected = (selected == region) ? nil : region
                    }
                }
            }
            .padding(.horizontal, 18)
        }
    }

    @ViewBuilder
    private func chip(label: String, color: Color, isSelected: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(label)
                    .font(Theme.label(12))
                    .tracking(0.5)
            }
            .foregroundStyle(isSelected ? .white : Theme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(isSelected ? color.opacity(0.35) : Color.white.opacity(0.05))
            )
            .overlay(
                Capsule().stroke(isSelected ? color : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
