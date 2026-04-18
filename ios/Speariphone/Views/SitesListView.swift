//
//  SitesListView.swift
//  Speariphone
//

import SwiftUI

struct SitesListView: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    @State private var query: String = ""
    @State private var sort: SortMode = .quality
    @State private var regionFilter: DiveRegion?

    enum SortMode: String, CaseIterable, Identifiable {
        case quality = "Best Now"
        case name = "A–Z"
        case visibility = "Viz"
        case fish = "Fish"
        var id: String { rawValue }
    }

    var sites: [DiveSite] {
        var base = DiveSites.all
        if let r = regionFilter { base = base.filter { $0.region == r } }
        if !query.isEmpty {
            base = base.filter {
                $0.name.localizedCaseInsensitiveContains(query)
                || $0.region.rawValue.localizedCaseInsensitiveContains(query)
                || $0.targetSpecies.joined().localizedCaseInsensitiveContains(query)
            }
        }
        switch sort {
        case .quality:
            return base.sorted { (a, b) in
                (conditions.conditions(for: a)?.divingScore ?? 0)
                    > (conditions.conditions(for: b)?.divingScore ?? 0)
            }
        case .name:
            return base.sorted { $0.name < $1.name }
        case .visibility:
            return base.sorted { (a, b) in
                (conditions.conditions(for: a)?.visibilityFt ?? 0)
                    > (conditions.conditions(for: b)?.visibilityFt ?? 0)
            }
        case .fish:
            return base.sorted { (a, b) in
                (conditions.conditions(for: a)?.fishProbability ?? 0)
                    > (conditions.conditions(for: b)?.fishProbability ?? 0)
            }
        }
    }

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 14) {
                    header
                        .padding(.horizontal, 18)
                        .padding(.top, 4)

                    RegionFilterBar(selected: $regionFilter)

                    ForEach(sites) { site in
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
        .navigationTitle("Dive Sites")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: DiveSite.self) { site in
            SiteDetailView(site: site)
        }
        .searchable(text: $query, prompt: "Search sites, regions, species")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CALIFORNIA COAST")
                        .font(Theme.label())
                        .tracking(3)
                        .foregroundStyle(Theme.brandTeal)
                    Text("\(DiveSites.all.count) dive sites")
                        .font(Theme.display(28))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                if let r = conditions.lastRefreshed {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("UPDATED")
                            .font(Theme.label(10))
                            .tracking(2)
                            .foregroundStyle(Theme.textTertiary)
                        Text(r, style: .relative)
                            .font(Theme.mono(12))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }

            Picker("Sort", selection: $sort) {
                ForEach(SortMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

// MARK: - Row card

struct SiteRowCard: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    let site: DiveSite

    var body: some View {
        let c = conditions.conditions(for: site)
        HStack(spacing: 14) {
            regionOrb
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(site.name)
                        .font(Theme.title(17))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    if favorites.isFavorite(site) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.coralAccent)
                    }
                }
                Text(site.region.rawValue.uppercased())
                    .font(Theme.label(10))
                    .tracking(2)
                    .foregroundStyle(Theme.textTertiary)
                HStack(spacing: 14) {
                    metric(icon: "eye.fill",
                           value: c.map { "\($0.visibilityFt)′" } ?? "—",
                           label: "viz")
                    metric(icon: "thermometer.medium",
                           value: c.map { String(format: "%.0f°", $0.waterTempF) } ?? "—",
                           label: "water")
                    metric(icon: "water.waves",
                           value: c.map { String(format: "%.1f′", $0.swellHeightFt) } ?? "—",
                           label: "swell")
                    metric(icon: "wind",
                           value: c.map { String(format: "%.0f", $0.windSpeedMph) } ?? "—",
                           label: "mph")
                }
            }
            Spacer()
            qualityPill(c: c)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.cardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Theme.cardStroke, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.25), radius: 18, y: 8)
    }

    private var regionOrb: some View {
        ZStack {
            Circle()
                .fill(Color(hex: site.region.color).opacity(0.25))
                .frame(width: 56, height: 56)
                .blur(radius: 6)
            Circle()
                .fill(Color(hex: site.region.color))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: icon(for: site.entryType))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                )
        }
    }

    private func icon(for type: DiveSite.EntryType) -> String {
        switch type {
        case .beach: return "beach.umbrella"
        case .boat:  return "ferry.fill"
        case .kayak: return "figure.outdoor.cycle"
        case .shore: return "mountain.2.fill"
        case .cove:  return "water.waves.and.arrow.trianglehead.up"
        }
    }

    @ViewBuilder
    private func metric(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.brandTeal)
            Text(value)
                .font(Theme.mono(12))
                .foregroundStyle(Theme.textPrimary)
            Text(label)
                .font(Theme.label(9))
                .tracking(1)
                .foregroundStyle(Theme.textTertiary)
        }
    }

    @ViewBuilder
    private func qualityPill(c: SiteConditions?) -> some View {
        let q = c?.quality ?? .fair
        let pct = c?.divingScorePct ?? 0
        VStack(spacing: 2) {
            Text("\(pct)")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Text(q.rawValue)
                .font(Theme.label(9))
                .tracking(1)
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minWidth: 62)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(c.map { Theme.qualityGradient($0.quality) }
                      ?? LinearGradient(colors: [Theme.oceanSurface], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}
