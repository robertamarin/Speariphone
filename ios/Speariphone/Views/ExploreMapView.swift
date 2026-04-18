//
//  ExploreMapView.swift
//  Speariphone
//
//  California coast seen from above: hybrid realistic terrain, custom
//  pulsing pins tinted by live quality, floating glass filter bar, and a
//  hero panel that tracks the top-ranked site right now.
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
    @State private var refreshing = false

    private var filteredSites: [DiveSite] {
        guard let r = regionFilter else { return DiveSites.all }
        return DiveSites.all.filter { $0.region == r }
    }

    /// The site currently scoring highest, used for the floating hero card.
    private var topSite: (site: DiveSite, conditions: SiteConditions)? {
        let pairs = filteredSites.compactMap { site -> (DiveSite, SiteConditions)? in
            guard let c = conditions.conditions(for: site) else { return nil }
            return (site, c)
        }
        return pairs.max(by: { $0.1.divingScore < $1.1.divingScore })
    }

    var body: some View {
        ZStack(alignment: .top) {
            // MAP
            Map(position: $cameraPosition, selection: $selectedSite) {
                ForEach(filteredSites) { site in
                    Annotation(site.shortName, coordinate: site.coordinate) {
                        SiteMapPin(
                            site: site,
                            quality: conditions.conditions(for: site)?.quality,
                            isSelected: selectedSite?.id == site.id)
                            .onTapGesture {
                                Haptics.select()
                                selectedSite = site
                            }
                    }
                    .tag(site)
                }
            }
            .mapStyle(.hybrid(elevation: .realistic))
            .mapControlVisibility(.hidden)
            .ignoresSafeArea()

            // OVERLAYS
            VStack(spacing: 0) {
                header
                    .padding(.top, Theme.Space.sm)
                Spacer()
                bottomStack
            }
        }
        .navigationBarHidden(true)
        .sheet(item: $selectedSite) { site in
            NavigationStack {
                SiteDetailView(site: site)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(.ultraThinMaterial)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: Theme.Space.md) {
            HStack(spacing: Theme.Space.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SPEARO")
                        .font(Theme.Type.label(11)).tracking(5)
                        .foregroundStyle(Theme.Palette.brandTeal)
                    Text("California Coast")
                        .font(Theme.Type.title(20))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
                Spacer()
                refreshButton
            }
            .padding(.horizontal, Theme.Space.xl)

            RegionFilterBar(selected: $regionFilter)
        }
        .padding(.bottom, Theme.Space.md)
        .background(
            LinearGradient(
                colors: [
                    Theme.Palette.abyss.opacity(0.92),
                    Theme.Palette.abyss.opacity(0.55),
                    .clear],
                startPoint: .top, endPoint: .bottom)
            .frame(height: 220)
            .ignoresSafeArea(edges: .top),
            alignment: .top
        )
    }

    private var refreshButton: some View {
        Button {
            Haptics.impact()
            Task {
                refreshing = true
                await conditions.refreshAll(force: true)
                Haptics.success()
                refreshing = false
            }
        } label: {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Theme.Palette.deepOcean)
                .frame(width: 40, height: 40)
                .background(Theme.accentGradient, in: Circle())
                .overlay(
                    Circle().stroke(.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: Theme.Palette.brandTeal.opacity(0.45),
                        radius: 14, y: 4)
                .rotationEffect(.degrees(refreshing ? 360 : 0))
                .animation(
                    refreshing
                    ? .linear(duration: 1.1).repeatForever(autoreverses: false)
                    : .default,
                    value: refreshing)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bottom stack

    private var bottomStack: some View {
        VStack(spacing: Theme.Space.md) {
            if let top = topSite {
                topSiteCard(site: top.site, conditions: top.conditions)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            legendBar
        }
        .padding(.horizontal, Theme.Space.lg)
        .padding(.bottom, Theme.Space.lg)
    }

    private func topSiteCard(site: DiveSite, conditions: SiteConditions) -> some View {
        Button {
            Haptics.tap()
            selectedSite = site
        } label: {
            HStack(spacing: Theme.Space.md) {
                // Score orb
                ZStack {
                    Circle()
                        .fill(Theme.qualityGlow(conditions.quality))
                        .frame(width: 70, height: 70)
                        .blur(radius: 12)
                    Circle()
                        .stroke(Theme.qualityColor(conditions.quality),
                                lineWidth: 2)
                        .frame(width: 54, height: 54)
                    VStack(spacing: -2) {
                        Text("\(conditions.divingScorePct)")
                            .font(Theme.Type.numeric(20))
                            .foregroundStyle(Theme.Palette.textPrimary)
                        Text("SCORE")
                            .font(Theme.Type.label(8)).tracking(1.5)
                            .foregroundStyle(Theme.Palette.textTertiary)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("FIRING NOW")
                            .font(Theme.Type.label(9)).tracking(2.5)
                            .foregroundStyle(Theme.qualityColor(conditions.quality))
                        Circle()
                            .fill(Theme.qualityColor(conditions.quality))
                            .frame(width: 4, height: 4)
                        Text(conditions.quality.rawValue.uppercased())
                            .font(Theme.Type.label(9)).tracking(2)
                            .foregroundStyle(Theme.Palette.textSecondary)
                    }
                    Text(site.name)
                        .font(Theme.Type.headline(16))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .lineLimit(1)
                    HStack(spacing: 10) {
                        miniStat("eye.fill",
                                 "\(conditions.visibilityFt)ft")
                        miniStat("thermometer.medium",
                                 String(format: "%.0f°F", conditions.waterTempF))
                        miniStat("water.waves",
                                 String(format: "%.1fft", conditions.swellHeightFt))
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.Palette.textTertiary)
            }
            .padding(Theme.Space.md)
            .glassCard(radius: Theme.Radius.lg, raised: true)
        }
        .buttonStyle(.plain)
    }

    private func miniStat(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Theme.Palette.brandTeal)
            Text(text)
                .font(Theme.Type.mono(10, weight: .semibold))
                .foregroundStyle(Theme.Palette.textSecondary)
        }
    }

    // MARK: - Legend

    private var legendBar: some View {
        HStack(spacing: Theme.Space.md) {
            legendChip(.epic)
            legendChip(.good)
            legendChip(.fair)
            legendChip(.poor)
            legendChip(.blownOut)
        }
        .padding(.horizontal, Theme.Space.md)
        .padding(.vertical, 8)
        .background(
            Capsule().fill(Theme.Palette.deepOcean.opacity(0.82))
        )
        .overlay(Capsule().stroke(Theme.Palette.strokeMedium, lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 4)
    }

    private func legendChip(_ q: DiveQuality) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Theme.qualityColor(q))
                .frame(width: 7, height: 7)
                .shadow(color: Theme.qualityColor(q).opacity(0.7),
                        radius: 4)
            Text(q.rawValue.uppercased())
                .font(Theme.Type.label(9)).tracking(1.5)
                .foregroundStyle(Theme.Palette.textSecondary)
        }
    }
}

// MARK: - Region filter bar

struct RegionFilterBar: View {
    @Binding var selected: DiveRegion?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(label: "All",
                     color: Theme.Palette.brandTeal,
                     isSelected: selected == nil) {
                    Haptics.select()
                    selected = nil
                }
                ForEach(DiveRegion.allCases, id: \.self) { region in
                    chip(label: region.rawValue,
                         color: Color(hex: region.color),
                         isSelected: selected == region) {
                        Haptics.select()
                        selected = (selected == region) ? nil : region
                    }
                }
            }
            .padding(.horizontal, Theme.Space.xl)
        }
    }

    @ViewBuilder
    private func chip(label: String, color: Color, isSelected: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 7, height: 7)
                    .shadow(color: color.opacity(0.7), radius: 4)
                Text(label)
                    .font(Theme.Type.label(11)).tracking(1)
            }
            .foregroundStyle(isSelected
                             ? Theme.Palette.textPrimary
                             : Theme.Palette.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(isSelected
                               ? color.opacity(0.35)
                               : Theme.Palette.deepOcean.opacity(0.7))
            )
            .overlay(
                Capsule().stroke(isSelected
                                 ? color
                                 : Theme.Palette.strokeMedium,
                                 lineWidth: 1)
            )
            .animation(Theme.Motion.quick, value: isSelected)
        }
        .buttonStyle(.plain)
    }
}
