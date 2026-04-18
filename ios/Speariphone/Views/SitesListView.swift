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
        case quality = "Best"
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
                LazyVStack(spacing: Theme.Space.md) {
                    header
                        .padding(.horizontal, Theme.Space.lg)
                        .padding(.top, Theme.Space.xs)

                    RegionFilterBar(selected: $regionFilter)

                    if let top = sites.first {
                        NavigationLink(value: top) {
                            FeatureRowCard(site: top)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Theme.Space.lg)
                    }

                    ForEach(Array(sites.dropFirst().enumerated()), id: \.element.id) { idx, site in
                        NavigationLink(value: site) {
                            SiteRowCard(site: site, rank: idx + 2)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Theme.Space.lg)
                    }

                    Color.clear.frame(height: 120)
                }
                .padding(.vertical, Theme.Space.xs)
            }
            .refreshable {
                Haptics.tick()
                await conditions.refreshAll(force: true)
                Haptics.success()
            }
        }
        .navigationTitle("Dive Sites")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: DiveSite.self) { site in
            SiteDetailView(site: site)
        }
        .searchable(text: $query, prompt: "Search sites, regions, species")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CALIFORNIA COAST")
                        .font(Theme.Type.label(11)).tracking(3)
                        .foregroundStyle(Theme.Palette.brandTeal)
                    Text("\(DiveSites.all.count) dive sites")
                        .font(Theme.Type.display(30))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
                Spacer()
                if let r = conditions.lastRefreshed {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("UPDATED")
                            .font(Theme.Type.label(10)).tracking(2)
                            .foregroundStyle(Theme.Palette.textTertiary)
                        Text(r, style: .relative)
                            .font(Theme.Type.mono(12))
                            .foregroundStyle(Theme.Palette.textSecondary)
                    }
                }
            }

            Picker("Sort", selection: $sort) {
                ForEach(SortMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .onChange(of: sort) { _, _ in Haptics.select() }
        }
    }
}

// MARK: - Feature row (big hero card for current #1)

struct FeatureRowCard: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    let site: DiveSite

    var body: some View {
        let c = conditions.conditions(for: site)
        let q = c?.quality ?? .fair
        VStack(alignment: .leading, spacing: Theme.Space.md) {
            // Top row: badge + name + heart
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("FIRING NOW · #1")
                        .font(Theme.Type.label(10)).tracking(2.5)
                        .foregroundStyle(Theme.qualityColor(q))
                    Text(site.name)
                        .font(Theme.Type.display(24))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .lineLimit(2)
                    Text(site.region.rawValue.uppercased())
                        .font(Theme.Type.label(10)).tracking(2)
                        .foregroundStyle(Theme.Palette.textTertiary)
                }
                Spacer()
                qualityOrb(quality: q, score: c?.divingScore ?? 0)
            }

            // Metric strip
            HStack(spacing: Theme.Space.lg) {
                metric(icon: "eye.fill",
                       value: c.map { "\($0.visibilityFt)" } ?? "—",
                       unit: "ft viz")
                metric(icon: "thermometer.medium",
                       value: c.map { String(format: "%.0f", $0.waterTempF) } ?? "—",
                       unit: "°F water")
                metric(icon: "water.waves",
                       value: c.map { String(format: "%.1f", $0.swellHeightFt) } ?? "—",
                       unit: "ft swell")
                metric(icon: "wind",
                       value: c.map { String(format: "%.0f", $0.windSpeedMph) } ?? "—",
                       unit: "mph")
            }

            // Wave visualizer at the bottom
            WaveVisualizer(swellHeightFt: c?.swellHeightFt ?? 2.5,
                           periodSec: c?.swellPeriodSec ?? 10,
                           tint: Theme.qualityColor(q))
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(Theme.Space.lg)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                    .fill(Theme.raisedCardGradient)
                RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                    .fill(Theme.qualityGlow(q).opacity(0.25))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Theme.qualityColor(q).opacity(0.5), .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1)
        )
        .shadow(color: Theme.qualityColor(q).opacity(0.25), radius: 24, y: 10)
    }

    private func qualityOrb(quality: DiveQuality, score: Double) -> some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 4)
            Circle()
                .trim(from: 0, to: CGFloat(score))
                .stroke(Theme.qualityGradient(quality),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                CountUpText(value: score * 100,
                            font: Theme.Type.numeric(22),
                            color: Theme.Palette.textPrimary)
                Text(quality.rawValue.uppercased())
                    .font(Theme.Type.label(8)).tracking(1.5)
                    .foregroundStyle(Theme.qualityColor(quality))
            }
        }
        .frame(width: 72, height: 72)
    }

    private func metric(icon: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.Palette.brandTeal)
                Text(unit.uppercased())
                    .font(Theme.Type.label(9)).tracking(1)
                    .foregroundStyle(Theme.Palette.textTertiary)
            }
            Text(value)
                .font(Theme.Type.numeric(22))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Standard row (refined)

struct SiteRowCard: View {
    @EnvironmentObject var conditions: ConditionsStore
    @EnvironmentObject var favorites: FavoritesStore
    let site: DiveSite
    var rank: Int? = nil

    var body: some View {
        let c = conditions.conditions(for: site)
        let q = c?.quality ?? .fair
        let forecast = conditions.forecast(for: site)

        HStack(spacing: Theme.Space.md) {
            // Rank pill
            if let rank {
                Text("\(rank)")
                    .font(Theme.Type.mono(12))
                    .foregroundStyle(Theme.Palette.textTertiary)
                    .frame(width: 22)
            }

            // Region orb
            regionOrb

            // Body
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Text(site.name)
                        .font(Theme.Type.title(16))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .lineLimit(1)
                    if favorites.isFavorite(site) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.Palette.coral)
                    }
                }
                HStack(spacing: 8) {
                    Text(site.region.rawValue.uppercased())
                        .font(Theme.Type.label(9)).tracking(1.5)
                        .foregroundStyle(Theme.Palette.textTertiary)
                    Circle().fill(Theme.Palette.strokeStrong).frame(width: 3, height: 3)
                    Text(site.difficulty.rawValue.uppercased())
                        .font(Theme.Type.label(9)).tracking(1.5)
                        .foregroundStyle(Theme.Palette.textTertiary)
                }
                HStack(spacing: 10) {
                    miniMetric(icon: "eye.fill",
                               value: c.map { "\($0.visibilityFt)'" } ?? "—")
                    miniMetric(icon: "thermometer.medium",
                               value: c.map { String(format: "%.0f°", $0.waterTempF) } ?? "—")
                    miniMetric(icon: "water.waves",
                               value: c.map { String(format: "%.1f", $0.swellHeightFt) } ?? "—")
                }
            }

            Spacer(minLength: 6)

            // Trailing cluster: trend mini-chart + score badge
            VStack(alignment: .trailing, spacing: 6) {
                if !forecast.isEmpty {
                    MetricBar(values: forecast.prefix(8).map { $0.divingScore * 100 },
                              tint: Theme.qualityColor(q),
                              height: 16)
                        .frame(width: 38)
                }
                scoreBadge(q: q, score: c?.divingScore ?? 0)
            }
        }
        .padding(Theme.Space.md)
        .glassCard(radius: Theme.Radius.lg)
    }

    private var regionOrb: some View {
        ZStack {
            Circle()
                .fill(Color(hex: site.region.color).opacity(0.28))
                .frame(width: 52, height: 52)
                .blur(radius: 8)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: site.region.color),
                            Color(hex: site.region.color).opacity(0.6)
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .frame(width: 40, height: 40)
                .overlay(
                    Circle().stroke(.white.opacity(0.22), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: icon(for: site.entryType))
                        .font(.system(size: 15, weight: .bold))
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

    private func miniMetric(icon: String, value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Theme.Palette.brandTeal)
            Text(value)
                .font(Theme.Type.mono(11))
                .foregroundStyle(Theme.Palette.textSecondary)
        }
    }

    private func scoreBadge(q: DiveQuality, score: Double) -> some View {
        HStack(spacing: 4) {
            Text("\(Int((score * 100).rounded()))")
                .font(Theme.Type.numeric(18))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(
            Capsule().fill(Theme.qualityGradient(q))
        )
        .overlay(
            Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: Theme.qualityColor(q).opacity(0.6), radius: 10, y: 0)
    }
}
